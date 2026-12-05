#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_REPOSITORY:-}" = killjoy00/robloxdev
if [[ "${1:-}" == listing || "${1:-}" == passes ]]; then test "${GITHUB_RUN_ATTEMPT:-}" = 1;fi
mode=${1:?mode}
# Restrict the remaining-launch workflow to the manifest-selected modes.
if [[ "${GITHUB_WORKFLOW:-}" == "EZ Trivia remaining launch requirements" ]]; then
  retry=games/ez-trivia/listing/launch-retry-v1.json
  jq -e '(.scope|type)=="array" and .visibility_change==false and .zero_badge_cost==true' "$retry" >/dev/null
  if ! jq -e --arg mode "$mode" '(.scope|index($mode))!=null' "$retry" >/dev/null;then echo "EZ_LAUNCH_SKIPPED $mode";exit 0;fi
fi
m=games/ez-trivia/listing/launch-release-v3.json
u=$(jq -er '.universe_id|select(.=="10780773350")' "$m");p=$(jq -er '.place_id|select(.=="104059448588974")' "$m")
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="ez-trivia" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
base=https://apis.roblox.com;out=launch-results;mkdir -p "$out"
api(){ curl -sS --max-time 45 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
check(){ if [[ "$1" != 2* ]];then echo "EZ_LAUNCH_BLOCKED $mode HTTP $1";jq -c '{code,message,error,errors}' "$2" || true;exit 1;fi; }
readapi(){ local file=$1;shift;local code;code=$(api "$@" -o "$file" -w '%{http_code}');check "$code" "$file"; }
case "$mode" in
settings)
  endpoint="$base/cloud/v2/universes/$u"
  readapi "$out/universe-before.json" "$endpoint"
  jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$out/universe-before.json" >/dev/null
  echo "EZ_UNIVERSE_BEFORE $(jq -c '{displayName,description,visibility,ageRating,voiceChatEnabled,privateServerPriceRobux}' "$out/universe-before.json")"
  # Universe.description is read-only according to Roblox's Universe schema.
  # Update the root-place description, without reuploading any approved artwork.
  desc=$(jq -er .listing_description games/ez-trivia/listing/launch-retry-v1.json)
  asset="$base/assets/v1/assets/$p"
  readapi "$out/place-description-before.json" "$asset?readMask=icon,previews,description"
  jq -n --arg id "$p" --arg desc "$desc" '{assetId:$id,description:$desc}' > "$out/place-description-request.json"
  if ! jq -e --arg desc "$desc" '.description==$desc' "$out/place-description-before.json" >/dev/null;then
    readapi "$out/place-description-update.json" -X PATCH "$asset?updateMask=description" --form "request=$(cat "$out/place-description-request.json");type=application/json"
    if jq -e '.path|strings|test("^operations/[A-Za-z0-9_-]+$")' "$out/place-description-update.json" >/dev/null 2>&1;then
      op=$(jq -r .path "$out/place-description-update.json")
      for _ in $(seq 1 30);do
        readapi "$out/place-description-operation.json" "$base/assets/v1/$op"
        if jq -e '.done==true' "$out/place-description-operation.json" >/dev/null;then
          jq -e '.error==null' "$out/place-description-operation.json" >/dev/null;break
        fi
        sleep 2
      done
      jq -e '.done==true and .error==null' "$out/place-description-operation.json" >/dev/null
    fi
  fi
  readapi "$out/place-description-after.json" "$asset?readMask=icon,previews,description"
  jq -e --arg desc "$desc" --slurpfile old "$out/place-description-before.json" '.description==$desc and .icon==$old[0].icon and .previews==$old[0].previews' "$out/place-description-after.json" >/dev/null
  echo "EZ_ROOT_DESCRIPTION_VERIFIED"
  # The asset description and the experience's root Place metadata are distinct in practice.
  # The documented Cloud Update Place operation is the supported route to universe description.
  placeEndpoint="$endpoint/places/$p"
  readapi "$out/cloud-place-before.json" "$placeEndpoint"
  jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u+"/places/"+$p)' "$out/cloud-place-before.json" >/dev/null
  if ! jq -e --arg desc "$desc" '.description==$desc' "$out/cloud-place-before.json" >/dev/null;then
    jq -n --arg desc "$desc" '{description:$desc}' > "$out/cloud-place-request.json"
    code=$(api -X PATCH "$placeEndpoint?updateMask=description" -H "Content-Type: application/json" --data-binary @"$out/cloud-place-request.json" -o "$out/cloud-place-update.json" -w '%{http_code}')
    if [[ "$code" == 2* ]];then
      readapi "$out/cloud-place-after.json" "$placeEndpoint"
      jq -e --arg desc "$desc" '.description==$desc' "$out/cloud-place-after.json" >/dev/null
      echo "EZ_CLOUD_PLACE_DESCRIPTION_VERIFIED"
    else
      echo "EZ_CLOUD_PLACE_DESCRIPTION_BLOCKED HTTP $code (requires universe.place:write)"
      jq -c '{code,message,error,errors}' "$out/cloud-place-update.json" || true
    fi
  else
    echo "EZ_CLOUD_PLACE_DESCRIPTION_ALREADY_VERIFIED"
  fi
  readapi "$out/universe-after.json" "$endpoint"
  jq -e --slurpfile old "$out/universe-before.json" '.visibility==$old[0].visibility' "$out/universe-after.json" >/dev/null
  if jq -e --arg desc "$desc" '.description==$desc' "$out/universe-after.json" >/dev/null;then
    echo "EZ_UNIVERSE_DESCRIPTION_VERIFIED"
  else
    echo "EZ_UNIVERSE_DESCRIPTION_NOT_YET_REFLECTED $(jq -c '{description,visibility}' "$out/universe-after.json")"
  fi
  # Roblox requires an already-public experience to enable native private servers.
  # Never make an experience public, change a pre-existing different price, or spend Robux.
  if ! jq -e '.visibility=="PUBLIC"' "$out/universe-after.json" >/dev/null;then
    echo "EZ_PRIVATE_SERVER_BLOCKED experience not public"
    exit 0
  fi
  price=$(jq -er '.private_server_price|select(.==49)' "$m")
  current=$(jq -r '.privateServerPriceRobux // "unset"' "$out/universe-after.json")
  if [[ "$current" == unset ]];then
    jq -n --argjson price "$price" '{privateServerPriceRobux:$price}' > "$out/private-server-request.json"
    readapi "$out/private-server-update.json" -X PATCH "$endpoint?updateMask=privateServerPriceRobux" -H "Content-Type: application/json" --data-binary @"$out/private-server-request.json"
  elif [[ "$current" != "$price" ]];then echo "EZ_PRIVATE_SERVER_BLOCKED existing subscription price $current differs; not changing";exit 1;fi
  readapi "$out/private-server-after.json" "$endpoint"
  jq -e --argjson price "$price" '.privateServerPriceRobux==$price and .visibility=="PUBLIC"' "$out/private-server-after.json" >/dev/null
  echo "EZ_NATIVE_PRIVATE_SERVER_PRICE_VERIFIED $price"
  ;;
audit)
  for spec in "universe $base/cloud/v2/universes/$u" "home $base/thumbnail-personalization-api/v1/universes/$u/thumbnails" "home-active $base/thumbnail-personalization-api/v1/universes/$u/personalization?status=Active" "products $base/developer-products/v2/universes/$u/developer-products/creator" "passes $base/game-passes/v1/universes/$u/game-passes/creator";do
    name=${spec%% *};url=${spec#* };code=$(api "$url" -o "$out/$name.json" -w '%{http_code}')
    echo "EZ_AUDIT $name $code"
    # Print only configuration/IDs, no secrets or private player data.
    jq -c 'del(.secrets,.apiKey,.creatorDetails)' "$out/$name.json" | head -c 16000;echo
  done
  curl -fsS --max-time 25 "https://games.roblox.com/v1/games?universeIds=$u" > "$out/public-game.json"
  jq -c '.data[]|{id,rootPlaceId,name,description,creator,genre,genre_l1,genre_l2,isAllGenre,createVipServers,price,playing,visits}' "$out/public-game.json"
  ;;
listing)
  readapi "$out/before.json" "$base/assets/v1/assets/$p?readMask=icon,previews,description,creationContext"
  creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' "$out/before.json")
  if [[ -z "$creator" ]];then creator=$(curl -fsS --max-time 25 "https://games.roblox.com/v1/games?universeIds=$u"|jq -ce --arg p "$p" '.data[0]|select((.rootPlaceId|tostring)==$p)|.creator|select(.id>0)|if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end');fi
  test -n "$creator"
  echo '{}' > "$out/images.json"
  for name in icon $(jq -r '.previews[].key' "$m");do
    request=$(jq -cn --arg name "EZ Trivia Launch $name" --argjson creator "$creator" '{assetType:"Image",displayName:$name,description:"Original illustrated game feature artwork, not a gameplay screenshot",creationContext:{creator:$creator,assetPrivacy:"OpenUse",expectedPrice:0}}')
    readapi "$out/$name-operation.json" "$base/assets/v1/assets" --form "request=$request;type=application/json" --form "fileContent=@launch-art/$name.png;type=image/png"
    op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "$out/$name-operation.json")
    for _ in $(seq 1 30);do readapi "$out/$name-operation.json" "$base/assets/v1/$op";if jq -e '.done==true' "$out/$name-operation.json" >/dev/null;then break;fi;sleep 2;done
    id=$(jq -er 'select(.done==true and .error==null)|.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "$out/$name-operation.json")
    state=$(jq -r '.response.moderationResult.moderationState // "unknown"' "$out/$name-operation.json")
    jq --arg key "$name" --arg id "$id" --arg state "$state" '.+{($key):{id:$id,moderation:$state}}' "$out/images.json" > "$out/tmp.json";mv "$out/tmp.json" "$out/images.json"
    echo "EZ_LAUNCH_IMAGE $name $id $state"
  done
  # Preserve unknown previews and every old asset reference in the rollback receipt.
  # Read moderation before replacing the icon; retain approved old icon if new is pending.
  for _ in $(seq 1 10);do
    approved=0
    for name in $(jq -r 'keys[]' "$out/images.json");do
      id=$(jq -r --arg n "$name" '.[$n].id' "$out/images.json")
      readapi "$out/$name-readback.json" "$base/assets/v1/assets/$id"
      state=$(jq -r '.moderationResult.moderationState // "unknown"' "$out/$name-readback.json")
      jq --arg n "$name" --arg s "$state" '.[$n].moderation=$s' "$out/images.json" > "$out/tmp.json";mv "$out/tmp.json" "$out/images.json"
      [[ "$state" == Approved ]] && approved=$((approved+1))
    done
    [[ "$approved" == 6 ]] && break
    sleep 5
  done
  cat "$out/images.json"
  icon=$(jq -r '.icon|select(.moderation=="Approved")|.id' "$out/images.json")
  previews=$(jq -cn --slurpfile m "$m" --slurpfile a "$out/images.json" --slurpfile old "$out/before.json" '[ $m[0].previews[] | select($a[0][.key].moderation=="Approved") | {asset:("assets/"+$a[0][.key].id),altText:.altText} ] as $new | [($old[0].previews // [])[]] as $oldlist | ($new+[ $oldlist[] | select(.asset as $asset|all($new[];.asset!=$asset)) ]) | if length<=10 then . else error("preview capacity; retain original") end')
  request=$(jq -cn --arg id "$p" --arg icon "$icon" --argjson previews "$previews" --arg desc "$(jq -r .description "$m")" --slurpfile old "$out/before.json" '{assetId:$id,icon:(if $icon!="" then "assets/"+$icon else $old[0].icon end),previews:$previews,description:$desc}')
  readapi "$out/update.json" -X PATCH "$base/assets/v1/assets/$p?updateMask=icon,previews,description" --form "request=$request;type=application/json"
  if jq -e '.path|strings|test("^operations/")' "$out/update.json" >/dev/null 2>&1;then op=$(jq -r .path "$out/update.json");for _ in $(seq 1 30);do readapi "$out/update.json" "$base/assets/v1/$op";if jq -e '.done==true' "$out/update.json" >/dev/null;then jq -e '.error==null' "$out/update.json";break;fi;sleep 2;done;fi
  readapi "$out/after.json" "$base/assets/v1/assets/$p?readMask=icon,previews,description"
  jq -e --argjson request "$request" '.icon==$request.icon and .previews==$request.previews and .description==$request.description' "$out/after.json" >/dev/null
  echo "EZ_LISTING_V3_VERIFIED $approved of 6 approved"
  ;;
passes|product)
  if [[ "$mode" == passes ]];then endpoint="$base/game-passes/v1/universes/$u/game-passes";rows=$(jq -c '.passes[]' "$m");listkey=gamePasses;idkey=gamePassId;else endpoint="$base/developer-products/v2/universes/$u/developer-products";rows=$(jq -c .product "$m");listkey=developerProducts;idkey=productId;fi
  readapi "$out/list.json" "$endpoint/creator"
  jq -e --arg list "$listkey" '(.[$list] // .data)|type=="array"' "$out/list.json" >/dev/null
  jq -e '(.nextPageToken // .nextPageCursor // "")==""' "$out/list.json" >/dev/null
  while IFS= read -r row;do
    key=$(jq -r .key <<<"$row");name=$(jq -r .name <<<"$row");desc=$(jq -r .description <<<"$row");price=$(jq -r .price <<<"$row")
    count=$(jq --arg l "$listkey" --arg n "$name" '[ (.[$l] // .data)[]|select(.name==$n)]|length' "$out/list.json")
    if [[ "$count" == 0 ]];then
      readapi "$out/$key-create.json" -X POST "$endpoint" --form-string "name=$name" --form-string "description=$desc" --form-string "price=$price" --form-string "isForSale=false" --form "imageFile=@launch-art/$key.png;type=image/png"
      id=$(jq -er --arg k "$idkey" '(.[$k] // .id)|tostring|select(test("^[1-9][0-9]*$"))' "$out/$key-create.json")
    elif [[ "$count" == 1 ]];then id=$(jq -er --arg l "$listkey" --arg n "$name" --arg k "$idkey" '(.[$l] // .data)[]|select(.name==$n)|(.[$k] // .id)|tostring' "$out/list.json");else echo "Ambiguous duplicate $key";exit 1;fi
    readapi "$out/$key.json" "$endpoint/$id/creator"
    jq -e --arg id "$id" --arg k "$idkey" --arg n "$name" --arg d "$desc" '(.[$k]|tostring)==$id and .name==$n and .description==$d and .isForSale==false' "$out/$key.json" >/dev/null
    echo "EZ_PROVISIONED $key $id OFF_SALE $price"
  done <<<"$rows"
  ;;
badges)
  curl -fsS --max-time 25 "https://badges.roblox.com/v1/universes/$u/badges?limit=100" > "$out/badges-before.json"
  jq -e '.data|type=="array"' "$out/badges-before.json" >/dev/null
  jq -e '(.nextPageCursor // "")==""' "$out/badges-before.json" >/dev/null
  readapi "$out/badge-universe.json" "$base/cloud/v2/universes/$u"
  jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$out/badge-universe.json" >/dev/null
  source=$(jq -er 'if (.user // ""|test("^users/[1-9][0-9]*$")) then 1 elif (.group // ""|test("^groups/[1-9][0-9]*$")) then 2 else error("unverified creator") end' "$out/badge-universe.json")
  while IFS= read -r row;do
    key=$(jq -r .key <<<"$row");name=$(jq -r .name <<<"$row");desc=$(jq -r .description <<<"$row")
    count=$(jq --arg n "$name" '[.data[]|select(.name==$n)]|length' "$out/badges-before.json")
    if [[ "$count" == 0 ]];then
      curl -fsS --max-time 25 "https://badges.roblox.com/v1/universes/$u/free-badges-quota" > "$out/$key-quota.json"
      echo "EZ_BADGE_QUOTA $(cat "$out/$key-quota.json")"
      quota=$(jq -er 'if type=="number" then . else (.freeBadgesRemaining // .freeBadgesQuota // .quota // .count) end|numbers' "$out/$key-quota.json")
      [[ "$quota" -ge 1 ]] || { echo "EZ_BADGE_BLOCKED free quota exhausted";exit 1; }
      readapi "$out/$key-create.json" -X POST "$base/legacy-badges/v1/universes/$u/badges" --form-string "name=$name" --form-string "description=$desc" --form-string "paymentSourceType=$source" --form-string "expectedCost=0" --form-string "isActive=true" --form "files=@launch-art/badge-$key.png;type=image/png"
      id=$(jq -er '.id|tostring|select(test("^[1-9][0-9]*$"))' "$out/$key-create.json")
    elif [[ "$count" == 1 ]];then id=$(jq -er --arg n "$name" '.data[]|select(.name==$n)|.id|tostring' "$out/badges-before.json");else exit 1;fi
    curl -fsS --max-time 25 "https://badges.roblox.com/v1/badges/$id" > "$out/$key.json"
    jq -e --arg id "$id" --arg n "$name" --arg u "$u" '(.id|tostring)==$id and .name==$n and (.awardingUniverse.id|tostring)==$u and .enabled==true' "$out/$key.json" >/dev/null
    echo "EZ_BADGE_PROVISIONED $key $id FREE"
  done < <(jq -c '.badges[]' "$m")
  ;;
home)
  # Never create a new personalization config if one already exists.
  endpoint="$base/thumbnail-personalization-api/v1/universes/$u"
  readapi "$out/home-before.json" "$endpoint/thumbnails"
  readapi "$out/home-active-before.json" "$endpoint/personalization?status=Active"
  cat "$out/home-before.json";cat "$out/home-active-before.json"
  # Resume verification of the four exact approved IDs from the previous write.
  # No further uploads, creates, updates, or stat resets in this mode.
  retry=games/ez-trivia/listing/launch-retry-v1.json
  if jq -e '.home_readback_only==true' "$retry" >/dev/null;then
    jq -e --arg u "$u" --arg p "$p" '.universe==$u and .place==$p and (.home_expected|length)==4 and ([.home_expected[].homepageThumbnailId]|unique|length)==4' "$retry" >/dev/null
    jq -e --slurpfile expected "$retry" '
      (.homepageThumbnails|type)=="array" and (.nextCursor // "")=="" 
    ' "$out/home-before.json" >/dev/null
    jq -e --slurpfile expected "$retry" '
      .homepageThumbnails as $actual |
      all($expected[0].home_expected[]; . as $item |
        ([$actual[]|select(.homepageThumbnailId==$item.homepageThumbnailId and (.assetId|tostring)==$item.assetId and .moderationStatus=="Approved" and .homepageThumbnailStatus=="Active")]|length)==1)
    ' "$out/home-before.json" >/dev/null
    echo "EZ_HOME_ALL_FOUR_APPROVED_READBACK"
    # The configuration response is experimental; log it verbatim and verify the
    # provider's thumbnail-level personalization flags independently.
    jq -e --slurpfile expected "$retry" '
      .homepageThumbnails as $actual |
      ([$actual[]|select(.personalizedConfigStatus=="Active")|.homepageThumbnailId]|sort)==([$expected[0].home_expected[].homepageThumbnailId]|sort)
    ' "$out/home-before.json" >/dev/null
    # Provider returns an opaque nextCursor even for this active configuration.
    # Match the exact config ID and all four active nested thumbnails, independent of cursor presence.
    jq -e --slurpfile expected "$retry" '
      .personalizedConfigs as $configs |
      ($configs|type)=="array" and
      ([$configs[]|select(.id==$expected[0].home_configuration_id and .personalizedConfigStatus=="Active")]|length)==1 and
      ([$configs[]|select(.id==$expected[0].home_configuration_id)|.thumbnails[]|select(.personalizedThumbnailStatus=="Active" and .homepageThumbnailStatus=="Active")|{homepageThumbnailId,assetId:(.assetId|tostring)}]|sort_by(.homepageThumbnailId))==
      ([$expected[0].home_expected[]|{homepageThumbnailId,assetId}]|sort_by(.homepageThumbnailId))
    ' "$out/home-active-before.json" >/dev/null
    echo "EZ_HOME_ACTIVE_VERIFIED $(jq -c '[.home_expected[].homepageThumbnailId]' "$retry")"
    exit 0
  fi
  # Fail closed on unrecognized response shapes; never reset existing personalization stats.
  # Fail closed if any earlier upload or rotation is present; never duplicate it.
  jq -e '(.homepageThumbnails|type)=="array" and (.homepageThumbnails|length)==0 and (.nextCursor // "")==""' "$out/home-before.json" >/dev/null
  jq -e '(.personalizedConfigs|type)=="array" and (.personalizedConfigs|length)==0' "$out/home-active-before.json" >/dev/null
  echo "EZ_HOME_EMPTY_INVENTORY_VERIFIED"
  echo '[]' > "$out/home-ids.json"
  for key in $(jq -r '.home[]' "$m");do
    readapi "$out/$key-upload.json" -X POST "$endpoint/thumbnails/uploads" --form "files=@launch-art/$key.png"
    # Opaque provider tokens can contain dots; URL-encode them as in Deep Trouble.
    op=$(jq -er --arg name "$key.png" '.fileToOperationIdDict[$name]|strings|select(length>0 and length<2048)' "$out/$key-upload.json")
    [[ "$op" =~ ^[A-Za-z0-9_.-]+$ ]]
    for _ in $(seq 1 35);do
      readapi "$out/$key-status.json" --get "$endpoint/thumbnails/uploads/status" --data-urlencode "operationIds=$op"
      id=$(jq -r '.uploadThumbnailStatusDict // {}|to_entries|if length==1 then .[0].value.homepageThumbnailId // empty else empty end|tostring' "$out/$key-status.json")
      if jq -e '.uploadStatus=="Finished" or .uploadStatus==2' "$out/$key-status.json" >/dev/null && [[ -n "$id" ]];then break;fi
      sleep 2
    done
    jq -e '(.uploadStatus=="Finished" or .uploadStatus==2) and ([.uploadThumbnailStatusDict[]|select(.homepageThumbnailId!=null and (.moderationStatus=="Approved" or .moderationStatus==null))]|length==1)' "$out/$key-status.json" >/dev/null
    [[ "$id" =~ ^[A-Za-z0-9_.-]+$ ]]
    echo "EZ_HOME_UPLOADED $key $id"
    jq --arg id "$id" '.+[$id]' "$out/home-ids.json" > "$out/temp.json";mv "$out/temp.json" "$out/home-ids.json"
  done
  jq -e 'length==4 and (unique|length)==4' "$out/home-ids.json" >/dev/null
  readapi "$out/home-after.json" "$endpoint/thumbnails"
  cat "$out/home-after.json"
  ids=$(cat "$out/home-ids.json")
  # Only submit if each returned homepage ID is present in the list. Roblox performs moderation and activation validation.
  jq -e --argjson ids "$ids" '[ .. | objects | .homepageThumbnailId? // empty | tostring ] as $present | all($ids[]; . as $id | ($present|index($id))!=null)' "$out/home-after.json" >/dev/null
  active=$(jq -r '(.personalizedConfigs // .configurations)|first|.id // empty' "$out/home-active-before.json")
  if [[ -n "$active" ]];then route=update;body=$(jq -cn --arg id "$active" --argjson ids "$ids" '{id:$id,homepageThumbnailIds:$ids}');else route=create;body=$(jq -cn --argjson ids "$ids" '{homepageThumbnailIds:$ids}');fi
  readapi "$out/home-update.json" -X POST "$endpoint/personalization/$route" -H "Content-Type: application/json" --data-binary "$body"
  readapi "$out/home-active-after.json" "$endpoint/personalization?status=Active"
  jq -e --argjson ids "$ids" '(.personalizedConfigs // .configurations)|length==1 and ((.[0].homepageThumbnailIds|map(tostring)|sort)==($ids|sort))' "$out/home-active-after.json" >/dev/null
  echo "EZ_HOME_ACTIVE_VERIFIED $ids"
  ;;
*)exit 1;;
esac

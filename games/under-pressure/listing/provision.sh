#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_REPOSITORY:-}" = killjoy00/robloxdev
if [[ "${1:-}" == listing || "${1:-}" == passes ]]; then test "${GITHUB_RUN_ATTEMPT:-}" = 1;fi
mode=${1:?mode}
m=games/under-pressure/listing/launch-v1.json
u=$(jq -er '.universe_id|select(.=="10780662763")' "$m");p=$(jq -er '.place_id|select(.=="111700655370661")' "$m")
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="under-pressure" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
base=https://apis.roblox.com;out=launch-results;mkdir -p "$out"
api(){ curl -sS --max-time 45 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
check(){ if [[ "$1" != 2* ]];then echo "DT_LAUNCH_BLOCKED $mode HTTP $1";jq -c '{code,message,error,errors}' "$2" || true;exit 1;fi; }
readapi(){ local file=$1;shift;local code;code=$(api "$@" -o "$file" -w '%{http_code}');check "$code" "$file"; }
readapi "$out/target.json" "$base/cloud/v2/universes/$u"
jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$out/target.json" >/dev/null
case "$mode" in
listing)
  readapi "$out/before.json" "$base/assets/v1/assets/$p?readMask=icon,previews,description,creationContext"
  readapi "$out/universe.json" "$base/cloud/v2/universes/$u"
  jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$out/universe.json" >/dev/null
  creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' "$out/before.json")
  if [[ -z "$creator" ]];then creator=$(curl -fsS --max-time 25 "https://games.roblox.com/v1/games?universeIds=$u"|jq -ce --arg p "$p" '.data[0]|select((.rootPlaceId|tostring)==$p)|.creator|select(.id>0)|if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end');fi
  test -n "$creator"
  echo '{}' > "$out/images.json"
  for name in icon $(jq -r '.previews[].key' "$m");do
    request=$(jq -cn --arg name "Deep Trouble Launch $name" --argjson creator "$creator" '{assetType:"Image",displayName:$name,description:"Original illustrated game feature artwork, not a gameplay screenshot",creationContext:{creator:$creator,assetPrivacy:"OpenUse",expectedPrice:0}}')
    readapi "$out/$name-operation.json" "$base/assets/v1/assets" --form "request=$request;type=application/json" --form "fileContent=@launch-art/$name.png;type=image/png"
    op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "$out/$name-operation.json")
    for _ in $(seq 1 30);do readapi "$out/$name-operation.json" "$base/assets/v1/$op";if jq -e '.done==true' "$out/$name-operation.json" >/dev/null;then break;fi;sleep 2;done
    id=$(jq -er 'select(.done==true and .error==null)|.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "$out/$name-operation.json")
    state=$(jq -r '.response.moderationResult.moderationState // "unknown"' "$out/$name-operation.json")
    jq --arg key "$name" --arg id "$id" --arg state "$state" '.+{($key):{id:$id,moderation:$state}}' "$out/images.json" > "$out/tmp.json";mv "$out/tmp.json" "$out/images.json"
    echo "DT_LAUNCH_IMAGE $name $id $state"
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
    [[ "$approved" == 4 ]] && break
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
  echo "DT_LISTING_VERIFIED $approved of 4 approved"
  ;;
passes)
  endpoint="$base/game-passes/v1/universes/$u/game-passes";rows=$(jq -c '.passes[]' "$m");listkey=gamePasses;idkey=gamePassId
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
    echo "DT_PROVISIONED $key $id OFF_SALE $price"
  done <<<"$rows"
  ;;
home)
  # Never create a new personalization config if one already exists.
  endpoint="$base/thumbnail-personalization-api/v1/universes/$u"
  readapi "$out/home-before.json" "$endpoint/thumbnails"
  readapi "$out/home-active-before.json" "$endpoint/personalization?status=Active"
  cat "$out/home-before.json";cat "$out/home-active-before.json"
  # Fail closed on unrecognized response shapes; never reset existing personalization stats.
  jq -e '(.personalizedConfigs // .configurations)|type=="array" and length<=1' "$out/home-active-before.json" >/dev/null
  echo '[]' > "$out/home-ids.json"
  for key in $(jq -r '.home[]' "$m");do
    readapi "$out/$key-upload.json" -X POST "$endpoint/thumbnails/uploads" --form "files=@launch-art/$key.png"
    op=$(jq -er '.fileToOperationIdDict|to_entries|select(length==1)|.[0].value|tostring' "$out/$key-upload.json")
    [[ "$op" =~ ^[A-Za-z0-9_-]+$ ]]
    for _ in $(seq 1 35);do
      readapi "$out/$key-status.json" "$endpoint/thumbnails/uploads/status?operationIds=$op"
      id=$(jq -r --arg op "$op" '.uploadThumbnailStatusDict[$op].homepageThumbnailId // empty' "$out/$key-status.json")
      if [[ "$(jq -r .uploadStatus "$out/$key-status.json")" == Finished && -n "$id" ]];then break;fi
      sleep 2
    done
    [[ "$id" =~ ^[A-Za-z0-9_-]+$ ]]
    echo "DT_HOME_UPLOADED $key $id"
    jq --arg id "$id" '.+[$id]' "$out/home-ids.json" > "$out/temp.json";mv "$out/temp.json" "$out/home-ids.json"
  done
  jq -e 'length==3 and (unique|length)==3' "$out/home-ids.json" >/dev/null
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
  echo "DT_HOME_ACTIVE_VERIFIED $ids"
  ;;
*)exit 1;;
esac

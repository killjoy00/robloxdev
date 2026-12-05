#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}" "${GH_TOKEN:?}"
test "$GITHUB_REPOSITORY" = killjoy00/robloxdev
test "$GITHUB_REF" = refs/heads/release/star-run-discovery-v2
test "$GITHUB_RUN_ATTEMPT" = 1
m=games/star-run/discovery/request.json
o=discovery-output
u=$(jq -er '.universe_id|select(.=="10780526228")' "$m");p=$(jq -er '.place_id|select(.=="94083437446941")' "$m")
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="star-run" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
base=https://apis.roblox.com

if [[ "$(jq -er .mode "$m")" == launch ]]; then
  mkdir -p "$o"
  endpoint="$base/cloud/v2/universes/$u"
  read_universe(){
    local target=$1 code
    code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$endpoint" -o "$target" -w '%{http_code}')
    echo "STAR_RUN_UNIVERSE_HTTP $code"
    [[ "$code" == 200 ]] || { jq -c '{code,message,error,errors}' "$target"; return 1; }
    jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$target" >/dev/null
    jq -c '{path,rootPlace,displayName,visibility,ageRating,voiceChatEnabled,privateServerPriceRobux,desktopEnabled,mobileEnabled,tabletEnabled,consoleEnabled,vrEnabled}' "$target"
  }
  read_universe "$o/universe-before.json"
  code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$p?readMask=icon,previews,description" -o "$o/listing.json" -w '%{http_code}')
  echo "STAR_RUN_LISTING_HTTP $code"
  [[ "$code" == 200 ]] || exit 1
  jq -c '{icon,previews,description}' "$o/listing.json"
  jq -e --slurpfile m "$m" '.icon==("assets/"+$m[0].assets.Image_icon.id) and ([.previews[].asset] | index("assets/"+$m[0].assets.Image_convoy.id)!=null and index("assets/"+$m[0].assets.Image_boss.id)!=null and index("assets/"+$m[0].assets.Image_starport.id)!=null) and (.description|length>0)' "$o/listing.json" >/dev/null
  # Use canonical Place API to read and repair the root name. Asset update
  # succeeded previously but did not establish canonical universe name.
  if jq -e '.displayName=="Roblox Development Test"' "$o/universe-before.json" >/dev/null;then
    place_endpoint="$base/cloud/v2/universes/$u/places/$p"
    curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$place_endpoint" -o "$o/place-before.json"
    echo "STAR_RUN_CANONICAL_PLACE_BEFORE $(jq -c '{path,displayName,root}' "$o/place-before.json")"
    jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u+"/places/"+$p) and .root==true' "$o/place-before.json" >/dev/null
    if jq -e '.displayName=="Roblox Development Test"' "$o/place-before.json" >/dev/null;then
      code=$(curl -sS --max-time 45 -X PATCH -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' "$place_endpoint?updateMask=displayName" -d '{"displayName":"Star/Run"}' -o "$o/place-name-update.json" -w '%{http_code}')
      echo "STAR_RUN_CANONICAL_NAME_UPDATE_HTTP $code"
      jq -c '{path,displayName,code,message,error,errors}' "$o/place-name-update.json"
      [[ "$code" == 200 ]] || exit 1
      jq -e '.displayName=="Star/Run"' "$o/place-name-update.json" >/dev/null
    else
      jq -e '.displayName=="Star/Run"' "$o/place-before.json" >/dev/null
    fi
    for j in $(seq 1 6);do
      read_universe "$o/universe-renamed.json"
      if jq -e --slurpfile before "$o/universe-before.json" '.displayName=="Star/Run" and .visibility==$before[0].visibility' "$o/universe-renamed.json" >/dev/null;then break;fi
      sleep 2
    done
    jq -e --slurpfile before "$o/universe-before.json" '.displayName=="Star/Run" and .visibility==$before[0].visibility' "$o/universe-renamed.json" >/dev/null
    curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$p?readMask=icon,previews,description" -o "$o/listing-renamed.json"
    jq -e --slurpfile old "$o/listing.json" '.icon==$old[0].icon and .previews==$old[0].previews and .description==$old[0].description' "$o/listing-renamed.json" >/dev/null
    echo "STAR_RUN_TITLE_VERIFIED"
  else
    jq -e '.displayName=="Star/Run"' "$o/universe-before.json" >/dev/null
  fi
  curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u" -o "$o/game-before.json"
  echo "STAR_RUN_PUBLIC_GAME_BEFORE $(jq -c '{data:[.data[]?|{id,rootPlaceId,name,genre,genre_l1,genre_l2,price,visits,playing,createVipServers}]}' "$o/game-before.json")"
  jq -e --arg u "$u" --arg p "$p" '(.data|type)=="array" and ((.data|length)==0 or ((.data|length)==1 and (.data[0].id|tostring)==$u and (.data[0].rootPlaceId|tostring)==$p and (.data[0].price==null or .data[0].price==0)))' "$o/game-before.json" >/dev/null
  if jq -e '.data|length==0' "$o/game-before.json" >/dev/null;then echo "STAR_RUN_PUBLIC_METADATA_UNAVAILABLE_BEFORE_ACTIVATION";fi
  code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/game-passes/v1/universes/$u/game-passes/creator" -o "$o/passes.json" -w '%{http_code}')
  echo "STAR_RUN_PASSES_HTTP $code"
  if [[ "$code" == 200 ]];then jq -c '{passes:[(.gamePasses // .data // [])[]|{gamePassId,id,name,price,isForSale}],nextPageToken,nextPageCursor}' "$o/passes.json";else jq -c '{code,message,error,errors}' "$o/passes.json";fi
  if jq -e '.visibility=="PUBLIC"' "$o/universe-before.json" >/dev/null;then
    echo "STAR_RUN_ALREADY_PUBLIC"
    exit 0
  fi
  jq -e '.visibility=="PRIVATE"' "$o/universe-before.json" >/dev/null
  code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/legacy-develop/v1/universes/$u/permissions" -o "$o/permissions.json" -w '%{http_code}')
  echo "STAR_RUN_LEGACY_PERMISSIONS_HTTP $code"
  jq -c '{canManage,canCloudEdit,errors,code,message}' "$o/permissions.json"
  [[ "$code" == 200 ]] && jq -e '.canManage==true' "$o/permissions.json" >/dev/null || { echo "STAR_RUN_ACTIVATION_BLOCKED_MANAGE_PERMISSION";exit 1; }
  # Owner explicitly approved public launch after live gameplay verification.
  # Do not change age ratings, audience restrictions, devices, prices or other games.
  # Roblox enforces account and maturity eligibility; do not bypass its decision.
  code=$(curl -sS --max-time 45 -X POST -H "x-api-key: $ROBLOX_API_KEY" "$base/legacy-develop/v1/universes/$u/activate" -o "$o/activation.json" -w '%{http_code}') || code=000
  echo "STAR_RUN_PUBLIC_ACTIVATION_HTTP $code"
  if [[ -s "$o/activation.json" ]];then jq -c '{errors,code,message}' "$o/activation.json" || true;fi
  for j in 1 2 3;do
    read_universe "$o/universe-after.json"
    if jq -e '.visibility=="PUBLIC"' "$o/universe-after.json" >/dev/null;then
      echo "STAR_RUN_PUBLIC_VERIFIED"
      if curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u" -o "$o/game-after.json";then
        echo "STAR_RUN_PUBLIC_GAME_AFTER $(jq -c '{data:[.data[]?|{id,rootPlaceId,name,genre,genre_l1,genre_l2,price,visits,playing,createVipServers}]}' "$o/game-after.json")"
        if jq -e --arg u "$u" --arg p "$p" '(.data|length)==1 and (.data[0].id|tostring)==$u and (.data[0].rootPlaceId|tostring)==$p and (.data[0].price==null or .data[0].price==0)' "$o/game-after.json" >/dev/null;then echo "STAR_RUN_FREE_ENTRY_VERIFIED";else echo "STAR_RUN_PUBLIC_LISTING_OR_PRICE_UNVERIFIED";fi
      fi
      exit 0
    fi
    sleep 2
  done
  echo "STAR_RUN_PUBLIC_NOT_VERIFIED"
  exit 1
fi
if [[ "$(jq -er .mode "$m")" == metrics ]]; then
  end=$(date -u +%Y-%m-%dT00:00:00Z)
  start=$(date -u -d '14 days ago' +%Y-%m-%dT00:00:00Z)
  for metric in UniqueUsersWithImpressions UniqueUsersWithPlaySessions EndToEndCVR QualifiedEndToEndCVR DailyActiveUsers ForwardD1Retention ForwardD7Retention ClientFpsP50 ClientCrashRate15m; do
    breakdown='[]'
    case "$metric" in UniqueUsersWith*|*CVR) breakdown='["AcquisitionSource"]';; Client*) breakdown='["Platform"]';; esac
    payload=$(jq -cn --arg m "$metric" --arg s "$start" --arg e "$end" --argjson b "$breakdown" '{metric:$m,granularity:"OneDay",startTime:$s,endTime:$e,breakdown:$b}')
    file="$o/metric-$metric.json"
    code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$payload" "$base/analytics-query-api/v1/universes/$u/metrics" -o "$file" -w '%{http_code}')
    echo "STAR_RUN_METRIC $metric HTTP=$code"
    if [[ "$code" == 401 || "$code" == 403 ]]; then
      jq -c '{code,message,error}' "$file";echo "STAR_RUN_ANALYTICS_READ_DENIED";exit 0
    fi
    if [[ "$code" != 2* ]]; then jq -c '{code,message,error}' "$file";continue;fi
    for j in $(seq 1 20); do
      if jq -e '.done==true' "$file" >/dev/null; then break;fi
      op=$(jq -er --arg u "$u" '.path|select(startswith("v1/universes/"+$u+"/operations/metrics/") and test("^[A-Za-z0-9/_-]+$"))' "$file")
      sleep 2
      curl -fsS --max-time 25 -H "x-api-key: $ROBLOX_API_KEY" "$base/analytics-query-api/$op" -o "$file"
    done
    jq -c '{done,error,series:[.response.values[]?|{breakdowns,dataPoints}]}' "$file"
  done
  exit 0
fi
api(){ curl -sS --max-time 45 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
check(){ if [[ "$1" != 2* ]]; then echo "::error::Roblox HTTP $1 $(basename "$2")"; jq -c '{code,message,error,errors}' "$2" || true; exit 1; fi; }
poll(){
 local file=$1 op
 op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "$file")
 for i in $(seq 1 35); do
   code=$(api "$base/assets/v1/$op" -o "$file" -w '%{http_code}');check "$code" "$file"
   if jq -e '.done==true' "$file" >/dev/null; then jq -e '.error==null' "$file" >/dev/null; return; fi
   sleep 2
 done
 exit 1
}
code=$(api "$base/assets/v1/assets/$p?readMask=icon,previews,description,creationContext" -o "$o/before.json" -w '%{http_code}');check "$code" "$o/before.json"
creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' "$o/before.json")
if [[ -z "$creator" ]]; then
  data=$(curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u")
  creator=$(jq -ce --arg p "$p" '.data[0] | select((.rootPlaceId|tostring)==$p) | .creator | select(.id>0) | if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end' <<< "$data")
fi
test -n "$creator"
mode=$(jq -er .mode "$m")
if [[ "$mode" == provision ]]; then
 echo '{}' > "$o/assets.json"
 for type in Image Audio; do
   if [[ "$type" == Image ]]; then key=images;ext=png;mime=image/png; else key=audio;ext=ogg;mime=audio/ogg;fi
   while read -r name; do
     [[ "$name" =~ ^[a-z]+$ ]]
     req=$(jq -cn --arg name "Star Run V2 $name" --arg type "$type" --argjson creator "$creator" '{assetType:$type,displayName:$name,description:("Original Star Run "+($type|ascii_downcase)+" / "+$name),creationContext:({creator:$creator,expectedPrice:0}+(if $type=="Image" then {assetPrivacy:"OpenUse"} else {} end))}')
     code=$(api "$base/assets/v1/assets" --form "request=$req;type=application/json" --form "fileContent=@$o/$name.$ext;type=$mime" -o "$o/$name.json" -w '%{http_code}')
     check "$code" "$o/$name.json";poll "$o/$name.json"
     id=$(jq -er '.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "$o/$name.json")
     state=$(jq -r '.response.moderationResult.moderationState // "unknown"' "$o/$name.json")
     jq --arg key "$name" --arg type "$type" --arg id "$id" --arg s "$state" '.+{($type+"_"+$key):{id:$id,state:$s,type:$type}}' "$o/assets.json" > "$o/tmp.json";mv "$o/tmp.json" "$o/assets.json"
     echo "STAR_RUN_MEDIA $type $name $id $state"
   done < <(jq -r --arg k "$key" '.[$k][]' "$m")
 done
 grant=$(jq -cn --arg u "$u" --argjson assets "$(jq '[.[]|select(.type=="Audio")|{assetId:(.id|tonumber)}]' "$o/assets.json")" '{subjectType:"Universe",subjectId:$u,action:"Use",requests:$assets}')
 code=$(api -X PATCH -H 'Content-Type: application/json' --data "$grant" "$base/asset-permissions-api/v1/assets/permissions" -o "$o/grants.json" -w '%{http_code}')
 check "$code" "$o/grants.json"
 jq -e '(.errors // []|length)==0 and (.successAssetIds|length)==5' "$o/grants.json" >/dev/null
 echo "STAR_RUN_SCORE_GRANTS 5"
elif [[ "$mode" == verify || "$mode" == activate ]]; then
 jq -e '(.assets|length)==9 and ([.assets[].id]|unique|length)==9' "$m" >/dev/null
 while IFS=$'\t' read -r key id type; do
   [[ "$id" =~ ^[1-9][0-9]*$ && "$key" =~ ^(Image|Audio)_[a-z]+$ ]]
   code=$(api "$base/assets/v1/assets/$id" -o "$o/check-$key.json" -w '%{http_code}');check "$code" "$o/check-$key.json"
   jq -e --arg id "$id" --arg type "$type" '(.assetId|tostring)==$id and .assetType==$type' "$o/check-$key.json" >/dev/null
   state=$(jq -r '.moderationResult.moderationState // "unknown"' "$o/check-$key.json");echo "STAR_RUN_MEDIA_STATUS $key $id $state"
   
 done < <(jq -r '.assets|to_entries[]|[.key,.value.id,.value.type]|@tsv' "$m")
 if [[ "$mode" == activate ]]; then
   for key in Image_icon Image_convoy Image_boss Image_starport; do
      jq -e '.moderationResult.moderationState=="Approved"' "$o/check-$key.json" >/dev/null || { echo "::notice::Discovery activation gated: image $key is not approved";exit 1; }
   done
   sha=$(jq -er '.published_sha|select(test("^[a-f0-9]{40}$"))' "$m")
   run=$(jq -er '.publication_run|numbers' "$m")
   curl -fsS -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$GITHUB_REPOSITORY/actions/runs/$run" -o "$o/publication.json"
   jq -e --arg sha "$sha" '.head_sha==$sha and .head_branch=="main" and .conclusion=="success"' "$o/publication.json" >/dev/null
   icon=$(jq -er '.assets.Image_icon.id' "$m")
   new=$(jq -c '[{asset:("assets/"+.assets.Image_convoy.id),altText:"Illustration of four cooperative Star/Run ships"},{asset:("assets/"+.assets.Image_boss.id),altText:"Illustration of a Star/Run boss battle"},{asset:("assets/"+.assets.Image_starport.id),altText:"Illustration of the Starport One flight deck"}]' "$m")
   previews=$(jq -cn --argjson new "$new" --slurpfile old "$o/before.json" '$new + [($old[0].previews // [])[] | select(.asset as $a | all($new[];.asset!=$a))][0:7]')
   request=$(jq -cn --arg id "$p" --arg icon "assets/$icon" --argjson previews "$previews" --arg desc "$(jq -r .description "$m")" '{assetId:$id,icon:$icon,previews:$previews,description:$desc}')
   printf "%s" "$request" > "$o/update-request.json"
   code=$(api -X PATCH "$base/assets/v1/assets/$p?updateMask=icon,previews,description" --form "request=<$o/update-request.json;type=application/json" -o "$o/update.json" -w '%{http_code}');check "$code" "$o/update.json"
   if jq -e '.path|strings|test("^operations/")' "$o/update.json" >/dev/null 2>&1;then poll "$o/update.json";fi
   code=$(api "$base/assets/v1/assets/$p?readMask=icon,previews,description" -o "$o/after.json" -w '%{http_code}');check "$code" "$o/after.json"
   jq -e --arg icon "assets/$icon" --argjson previews "$previews" --arg desc "$(jq -r .description "$m")" '.icon==$icon and .previews==$previews and .description==$desc' "$o/after.json" >/dev/null
   echo "STAR_RUN_LISTING_VERIFIED icon 3 thumbnails description"
 fi
else exit 1;fi

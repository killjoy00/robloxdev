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

# After owner dashboard setup, launch mode is read-only: no further activation attempts.
if [[ "$(jq -er .mode "$m")" == launch || "$(jq -er .mode "$m")" == audit ]]; then
  mkdir -p "$o"
  get(){
    local name=$1 url=$2 code
    code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$url" -o "$o/$name.json" -w '%{http_code}')
    echo "STAR_RUN_AUDIT $name HTTP=$code"
    if [[ "$code" != 200 ]];then jq -c '{code,message,error,errors}' "$o/$name.json" || true;return 1;fi
  }
  if get universe "$base/cloud/v2/universes/$u";then
    jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$o/universe.json" >/dev/null
    echo "STAR_RUN_UNIVERSE $(jq -c '{path,rootPlace,displayName,description,visibility,ageRating,voiceChatEnabled,privateServerPriceRobux,desktopEnabled,mobileEnabled,tabletEnabled,consoleEnabled,vrEnabled,genre,genreL1,genreL2}' "$o/universe.json")"
  fi
  if get place "$base/cloud/v2/universes/$u/places/$p";then
    jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u+"/places/"+$p) and .root==true' "$o/place.json" >/dev/null
    echo "STAR_RUN_PLACE $(jq -c '{path,displayName,description,root,maxPlayerCount}' "$o/place.json")"
  fi
  if get listing "$base/assets/v1/assets/$p?readMask=displayName,icon,previews,description";then
    echo "STAR_RUN_LISTING $(jq -c '{displayName,icon,previews,description}' "$o/listing.json")"
  fi
  if curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u" -o "$o/public-game.json";then
    jq -e --arg u "$u" --arg p "$p" '(.data|type)=="array" and all(.data[]; (.id|tostring)==$u and (.rootPlaceId|tostring)==$p)' "$o/public-game.json" >/dev/null
    echo "STAR_RUN_PUBLIC $(jq -c '{data:[.data[]|{id,rootPlaceId,name,description,genre,genre_l1,genre_l2,price,createVipServers,visits,playing,maxPlayers}]}' "$o/public-game.json")"
  else echo "STAR_RUN_PUBLIC_ENDPOINT_UNAVAILABLE";fi
  if get passes "$base/game-passes/v1/universes/$u/game-passes/creator";then
    echo "STAR_RUN_PASSES $(jq -c '{passes:[(.gamePasses // .data // [])[]|{gamePassId,id,name,price,isForSale}],nextPageToken,nextPageCursor}' "$o/passes.json")"
  fi
  echo "STAR_RUN_READ_ONLY_AUDIT_COMPLETE"
  exit 0
fi
# Bounded read-only leaderboard audit. Do not retain or print player IDs.
# Headless Roblox engine validation of the immutable published revision 38.
# No SavePlaceAsync, data-store operations, purchases, network or player mutation.
if [[ "$(jq -er .mode "$m")" == engine-audit ]]; then
  mkdir -p "$o"
  script=$(mktemp);body=$(mktemp)
  cat > "$script" <<'LUA'
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local Shared=assert(RS:FindFirstChild("Shared"))
local Server=assert(SSS:FindFirstChild("GameServer"))
local L=require(Shared.StarportLayout)
local Cinematics=require(Shared.StationCinematics)
local Port=require(Server.Starport)
local station=workspace:FindFirstChild("StarportOne")
if not station then Port.build();station=assert(workspace:FindFirstChild("StarportOne")) end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={station};params.RespectCanCollide=true
local blocked,missing,gaps={},{},{}
for i,pad in ipairs(L.Course) do
    local part=station:FindFirstChild("Gravity pad "..i)
    if not part or not part.CanCollide then table.insert(missing,i) end
    for _,x in ipairs({-1.6,0,1.6}) do
        for _,z in ipairs({-1.4,0,1.4}) do
            local point=Vector3.new(pad.x+x,pad.top+.12,pad.z+z)
            local hit=workspace:Raycast(point,Vector3.new(0,8,0),params)
            if hit then table.insert(blocked,{pad=i,part=hit.Instance.Name}) end
            local down=workspace:Raycast(point,Vector3.new(0,-1,0),params)
            if not down or down.Instance~=part then table.insert(missing,{pad=i,contact=down and down.Instance.Name or "none"}) end
        end
    end
    if i>1 then
        local gap,reach,ok=L.courseJump(L.Course[i-1],pad)
        table.insert(gaps,{pad=i,gap=gap,reach=reach,ok=ok})
    end
end
local gate=assert(station:FindFirstChild("LaunchGate"))
local base=gate:GetPivot()
local opaque={}
for _,part in ipairs(station:GetDescendants()) do
    if part:IsA("BasePart") and part.Transparency<.5 and part.CanQuery then table.insert(opaque,part) end
end
local visible=RaycastParams.new()
visible.FilterType=Enum.RaycastFilterType.Include;visible.FilterDescendantsInstances=opaque
local shots={}
for _,kind in ipairs({"depart","recovery","returnShip"}) do
    local hits={}
    for i=0,math.floor(Cinematics.Durations[kind]*10) do
        local shot=Cinematics.sample(kind,i/10)
        gate:PivotTo(base*CFrame.new(0,16*shot.gate,0))
        local cam=Vector3.new(table.unpack(shot.camera));local pos=Vector3.new(table.unpack(shot.p))+Vector3.new(0,.3,0)
        local hit=workspace:Raycast(cam,pos-cam,visible)
        if hit then table.insert(hits,{time=i/10,part=hit.Instance.Name}) end
    end
    shots[kind]={sampleCount=math.floor(Cinematics.Durations[kind]*10)+1,opaqueCenterRayHits=hits}
end
gate:PivotTo(base)
local t=game:GetService("TextService")
local font=Enum.Font.SourceSansBold
local widths={}
for _,label in ipairs({"Pause","Resume","Repair drones","Prism reversal","Reactor reboot","World 1/4"}) do
    local bounds=t:GetTextSize(label,16,font,Vector2.new(80,1000))
    table.insert(widths,{label=label,width=bounds.X,height=bounds.Y})
end
return {course={count=#L.Course,missing=missing,overhead=blocked,jumps=gaps},shots=shots,textMeasurement=widths,enginePlaceId=game.PlaceId,engineVersion=game.PlaceVersion}
LUA
  payload=$(jq -cn --rawfile script "$script" '{script:$script}')
  code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$payload" "$base/cloud/v2/universes/$u/places/$p/versions/38/luau-execution-session-tasks" -o "$body" -w '%{http_code}')
  echo "STAR_RUN_ENGINE_CREATE HTTP=$code"
  if [[ "$code" != 2* ]]; then jq -c '{code,message,error}' "$body";rm -f "$script" "$body";exit 0;fi
  taskpath=$(jq -er --arg u "$u" --arg p "$p" '.path|select(startswith("universes/"+$u+"/places/"+$p+"/versions/38/luau-execution-sessions/") and test("^[A-Za-z0-9/_-]+$"))' "$body")
  echo "STAR_RUN_ENGINE_TASK $taskpath"
  for i in $(seq 1 24); do
    code=$(curl -sS --max-time 20 -H "x-api-key: $ROBLOX_API_KEY" "$base/cloud/v2/$taskpath" -o "$body" -w '%{http_code}')
    if [[ "$code" != 200 ]];then echo "STAR_RUN_ENGINE_POLL HTTP=$code";jq -c '{code,message,error}' "$body";break;fi
    state=$(jq -r '.state' "$body")
    case "$state" in COMPLETE|FAILED|CANCELLED|CANCELED) break;;esac
    sleep 3
  done
  echo "STAR_RUN_ENGINE_RESULT $(jq -c '{state,error,output}' "$body")"
  rm -f "$script" "$body"
  exit 0
fi
if [[ "$(jq -er .mode "$m")" == journey-audit ]]; then
  mkdir -p "$o"
  for store in StarRun_Hop_v1 StarRun_Campaign_v1 StarRun_Convoy_v1; do
    body=$(mktemp)
    code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" --get --data-urlencode 'orderBy=value desc' --data-urlencode 'maxPageSize=10' "$base/cloud/v2/universes/$u/ordered-data-stores/$store/scopes/global/entries" -o "$body" -w '%{http_code}')
    echo "STAR_RUN_JOURNEY_BOARD $store HTTP=$code"
    if [[ "$code" == 200 ]];then
      jq -c '{sampleCount:(.orderedDataStoreEntries // .entries // []|length),hasMore:((.nextPageToken // "")!=""),values:[(.orderedDataStoreEntries // .entries // [])[]|.value]}' "$body"
    else jq -c '{code,message,error}' "$body" || true;fi
    rm -f "$body"
  done
  echo "STAR_RUN_JOURNEY_BOARD_AUDIT_COMPLETE"
  exit 0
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

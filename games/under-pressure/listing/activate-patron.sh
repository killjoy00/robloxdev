#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}" "${GH_TOKEN:?}" "${PUBLICATION_RUN:?}" "${PUBLICATION_SHA:?}"
test "${GITHUB_REPOSITORY:-}" = killjoy00/robloxdev
[[ "$PUBLICATION_RUN" =~ ^[0-9]+$ ]]
[[ "$PUBLICATION_SHA" =~ ^[a-f0-9]{40}$ ]]
test "$(git rev-parse HEAD)" = "$PUBLICATION_SHA"
u=10780662763;p=111700655370661;id=2108767654;price=79
desc=$(jq -er '.passes[]|select(.key=="patron" and .name=="Harbor Patron" and .price==79)|.description' games/under-pressure/listing/launch-v1.json)
grep -F 'id=2108767654,name="Harbor Patron",recommendedRobux=79' games/under-pressure/src/shared/PatronCatalog.luau >/dev/null
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="under-pressure" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
out=patron-results;mkdir -p "$out"
ghapi(){ curl -fsSL --max-time 35 -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$GITHUB_REPOSITORY/$1"; }
ghapi "actions/runs/$PUBLICATION_RUN" > "$out/run.json"
jq -e --arg sha "$PUBLICATION_SHA" '.head_sha==$sha and .head_branch=="build/under-pressure" and .event=="push" and .conclusion=="success" and .name=="Publish Under Pressure"' "$out/run.json" >/dev/null
ghapi "actions/runs/$PUBLICATION_RUN/jobs?per_page=100" > "$out/jobs.json"
job=$(jq -er '[.jobs[]|select(.name=="save" and .conclusion=="success" and any(.steps[]?;.name=="Publish the verified Under Pressure place only" and .conclusion=="success"))]|select(length==1)|.[0].id' "$out/jobs.json")
ghapi "actions/jobs/$job/logs" > "$out/publication.log"
rev=$(sed -nE 's/.*PUBLISHED_REVISION=([0-9]+).*/\1/p' "$out/publication.log" | tail -1)
[[ "$rev" =~ ^[0-9]+$ ]]
echo "DT_PATRON_TARGET_REVISION $rev"
base=https://apis.roblox.com;endpoint="$base/game-passes/v1/universes/$u/game-passes/$id"
api(){ curl -sS --max-time 45 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
readapi(){ local file=$1;shift;local code;code=$(api "$@" -o "$file" -w '%{http_code}');if [[ "$code" != 2* ]];then echo "DT_PATRON_BLOCKED HTTP $code";jq -c '{code,message,error,errors}' "$file" || true;exit 1;fi; }
readapi "$out/universe.json" "$base/cloud/v2/universes/$u"
jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$out/universe.json" >/dev/null
readapi "$out/before.json" "$endpoint/creator"
jq -e --arg id "$id" --arg desc "$desc" '(.gamePassId|tostring)==$id and .name=="Harbor Patron" and .description==$desc and (.iconAssetId|tonumber)>0' "$out/before.json" >/dev/null
if jq -e '.isForSale==true' "$out/before.json" >/dev/null;then
 jq -e --argjson price "$price" '(.priceInformation.defaultPriceInRobux // .price)==$price and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/before.json" >/dev/null
 echo "DT_PATRON_ALREADY_LIVE $id $price";exit 0
fi
jq -e '.isForSale==false' "$out/before.json" >/dev/null
# Preserve the exact published test and append a return marker after all assertions and cleanup.
jq -n --rawfile script games/under-pressure/tests/engine-smoke.luau '{script:($script+"\nreturn \"DT_PUBLISHED_ENGINE_PASS\"\n"),timeout:"60s"}' > "$out/engine-request.json"
readapi "$out/task.json" -X POST -H 'Content-Type: application/json' --data-binary @"$out/engine-request.json" "$base/cloud/v2/universes/$u/places/$p/versions/$rev/luau-execution-session-tasks"
path=$(jq -er .path "$out/task.json")
[[ "$path" == universes/"$u"/places/"$p"/versions/"$rev"/luau-execution-sessions/*/tasks/* ]]
for _ in $(seq 1 40);do
 readapi "$out/engine.json" "$base/cloud/v2/$path?view=FULL"
 state=$(jq -r .state "$out/engine.json");case "$state" in COMPLETE) break;;FAILED|CANCELLED) jq -c '{state,error,output}' "$out/engine.json";exit 1;;esac
 sleep 3
done
jq -c '{state,output,error}' "$out/engine.json"
jq -e '.state=="COMPLETE" and .error==null' "$out/engine.json" >/dev/null
if ! jq -e '.output.results|tostring|contains("DT_PUBLISHED_ENGINE_PASS")' "$out/engine.json" >/dev/null;then
  # print() output is separate from return values.
  readapi "$out/engine-logs.json" "$base/cloud/v2/$path/logs"
  jq -e '[..|strings|select(contains("DT_PUBLISHED_ENGINE_PASS"))]|length>0' "$out/engine-logs.json" >/dev/null
fi
echo "DT_ENGINE_VERIFIED $rev"
readapi "$out/update.json" -X PATCH "$endpoint" --form-string "price=$price" --form-string "isForSale=true" --form-string "isManagedPricingEnabled=false" --form-string "isTrialEnabled=false"
readapi "$out/after.json" "$endpoint/creator"
jq -e --arg id "$id" --arg desc "$desc" --argjson price "$price" '(.gamePassId|tostring)==$id and .name=="Harbor Patron" and .description==$desc and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$price and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/after.json" >/dev/null
echo "DT_PATRON_LIVE $id $price"
jq -c '{gamePassId,name,isForSale,price:(.priceInformation.defaultPriceInRobux // .price),isManagedPricingEnabled,isTrialEnabled,iconAssetId}' "$out/after.json"

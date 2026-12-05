#!/usr/bin/env bash
# Enable the exact verified cosmetic pass only after this commit has been published.
set -euo pipefail
: "${ROBLOX_API_KEY:?}" "${GH_TOKEN:?}" "${GITHUB_SHA:?}" "${GITHUB_REPOSITORY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_REPOSITORY}" = killjoy00/robloxdev
test "${GITHUB_RUN_ATTEMPT:-}" = 1
manifest=games/ez-trivia/listing/shop-activation-v1.json
u=$(jq -er '.universe_id|select(.=="10780773350")' "$manifest")
p=$(jq -er '.place_id|select(.=="104059448588974")' "$manifest")
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="ez-trivia" and .universe_id==$u and .place_id==$p and .auto_publish==true)' games.json >/dev/null
out=shop-activation-results
mkdir -p "$out"
gh() { curl -fsSL --max-time 30 -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$GITHUB_REPOSITORY/$1"; }
echo "Checking for a successful exact-commit Roblox publication before enabling sales."
published=false
for _ in $(seq 1 72); do
  gh "actions/workflows/build.yml/runs?branch=main&event=push&head_sha=$GITHUB_SHA&per_page=10" > "$out/build-runs.json"
  run=$(jq -r --arg sha "$GITHUB_SHA" '[.workflow_runs[]|select(.head_sha==$sha and .event=="push" and .head_branch=="main")]|first|.id // empty' "$out/build-runs.json")
  if [[ -n "$run" ]]; then
    gh "actions/runs/$run/jobs?per_page=100" > "$out/build-jobs.json"
    if jq -e '[.jobs[] | select(.name|startswith("publish (ez-trivia,")) | select(.status=="completed" and .conclusion=="success" and any(.steps[]?;.name=="Publish registered game place" and .conclusion=="success"))]|length==1' "$out/build-jobs.json" >/dev/null; then
      published=true;echo "PASS_ENTITLEMENT_PUBLICATION_VERIFIED $GITHUB_SHA $run";break
    fi
    if jq -e --argjson run "$run" 'any(.workflow_runs[];.id==$run and .status=="completed" and .conclusion!="success")' "$out/build-runs.json" >/dev/null; then
      echo "::error::Publication failed; leaving pass off sale.";exit 1
    fi
  fi
  sleep 5
done
if [[ "$published" != true ]]; then echo "::error::Exact publication not confirmed; leaving pass off sale.";exit 1;fi
base=https://apis.roblox.com
endpoint="$base/game-passes/v1/universes/$u/game-passes"
api() { curl -sS --max-time 40 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
# Require the exact new revision's engine smoke output BEFORE selling.
job=$(jq -er '[.jobs[]|select(.name|startswith("publish (ez-trivia,"))|select(.status=="completed" and .conclusion=="success")]|first|.id' "$out/build-jobs.json")
gh "actions/jobs/$job/logs" > "$out/publication.log"
rev=$(sed -nE 's/.*Published revision ([0-9]+).*/\1/p' "$out/publication.log" | tail -1)
[[ "$rev" =~ ^[0-9]+$ ]] || { echo "::error::No exact published revision in job log";exit 1; }
echo "EZ_SHOP_TARGET_REVISION $rev"
jq -n --rawfile script games/ez-trivia/tests/engine-smoke.luau '{script:$script,timeout:"60s"}' > "$out/engine-request.json"
ep="$base/cloud/v2/universes/$u/places/$p/versions/$rev/luau-execution-session-tasks"
code=$(api -X POST -H 'Content-Type: application/json' --data-binary @"$out/engine-request.json" "$ep" -o "$out/task.json" -w '%{http_code}')
[[ "$code" == 2* ]] || { echo "EZ_SHOP_ENGINE_BLOCKED $code";exit 1; }
path=$(jq -er .path "$out/task.json")
[[ "$path" == universes/"$u"/places/"$p"/versions/"$rev"/luau-execution-sessions/*/tasks/* ]]
for _ in $(seq 1 40);do
  code=$(api "$base/cloud/v2/$path?view=FULL" -o "$out/engine.json" -w '%{http_code}')
  test "$code" = 200
  state=$(jq -r .state "$out/engine.json")
  case "$state" in COMPLETE) break;;FAILED|CANCELLED) jq -c '{state,error}' "$out/engine.json";exit 1;;esac
  sleep 3
done
jq -c '{state,output,error}' "$out/engine.json"
jq -e '.state=="COMPLETE" and (.output|tostring|contains("EZ_SHOP_ENGINE_PASS"))' "$out/engine.json" >/dev/null
echo "EZ_SHOP_ENGINE_VERIFIED $rev"
# Preflight all four exact IDs and expected descriptions before changing any sale flag.
while IFS= read -r row;do
  key=$(jq -r .key <<<"$row");id=$(jq -r .id <<<"$row");name=$(jq -r .name <<<"$row");price=$(jq -r .price <<<"$row")
  desc=$(jq -er --arg k "$key" '.passes[]|select(.key==$k)|.description' games/ez-trivia/listing/launch-release-v3.json)
  grep -F "key=\"$key\",id=$id,name=\"$name\"" games/ez-trivia/src/shared/ShopConfig.luau >/dev/null
  code=$(api "$endpoint/$id/creator" -o "$out/$key-before.json" -w '%{http_code}')
  test "$code" = 200
  jq -e --arg id "$id" --arg n "$name" --arg d "$desc" '(.gamePassId|tostring)==$id and .name==$n and .description==$d and (.iconAssetId|tonumber)>0' "$out/$key-before.json" >/dev/null
  if jq -e '.isForSale==true' "$out/$key-before.json" >/dev/null;then
    jq -e --argjson p "$price" '(.priceInformation.defaultPriceInRobux // .price)==$p and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/$key-before.json" >/dev/null
  fi
done < <(jq -c '.passes[]' "$manifest")
while IFS= read -r row;do
  key=$(jq -r .key <<<"$row");id=$(jq -r .id <<<"$row");name=$(jq -r .name <<<"$row");price=$(jq -r .price <<<"$row")
  if ! jq -e '.isForSale==true' "$out/$key-before.json" >/dev/null;then
    code=$(api -X PATCH "$endpoint/$id" --form-string "price=$price" --form-string "isForSale=true" --form-string "isManagedPricingEnabled=false" --form-string "isTrialEnabled=false" -o "$out/$key-update.json" -w '%{http_code}')
    [[ "$code" == 2* ]] || { echo "EZ_SHOP_ACTIVATION_BLOCKED $key $code";exit 1; }
  fi
  code=$(api "$endpoint/$id/creator" -o "$out/$key-after.json" -w '%{http_code}');test "$code" = 200
  jq -e --arg id "$id" --arg n "$name" --argjson p "$price" '(.gamePassId|tostring)==$id and .name==$n and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$p and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/$key-after.json" >/dev/null
  echo "EZ_SHOP_PASS_LIVE $key $id $price"
done < <(jq -c '.passes[]' "$manifest")

# Existing Confetti Celebration developer product only; exact build and engine checks above.
if jq -e '.product!=null' "$manifest" >/dev/null;then
  id=$(jq -er '.product.id|select(.=="3740193818")' "$manifest")
  name=$(jq -er '.product.name|select(.=="Confetti Celebration")' "$manifest")
  price=$(jq -er '.product.price|select(.==19)' "$manifest")
  desc=$(jq -er '.product.description' games/ez-trivia/listing/launch-release-v3.json)
  jq -e '.state=="COMPLETE" and (.output|tostring|contains("EZ_CONFETTI_ENGINE_PASS"))' "$out/engine.json" >/dev/null
  productEndpoint="$base/developer-products/v2/universes/$u/developer-products/$id"
  code=$(api "$productEndpoint/creator" -o "$out/confetti-before.json" -w '%{http_code}');test "$code" = 200
  jq -e --arg id "$id" --arg n "$name" --arg d "$desc" '(.productId|tostring)==$id and .name==$n and .description==$d and (.isForSale|type)=="boolean"' "$out/confetti-before.json" >/dev/null
  if ! jq -e --argjson p "$price" '.isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$p and ((has("storePageEnabled")|not) or .storePageEnabled==false)' "$out/confetti-before.json" >/dev/null;then
    code=$(api -X PATCH "$productEndpoint" --form-string "price=$price" --form-string "isForSale=true" --form-string "storePageEnabled=false" -o "$out/confetti-update.json" -w '%{http_code}')
    [[ "$code" == 2* ]] || { echo "EZ_CONFETTI_ACTIVATION_BLOCKED $code";exit 1; }
  fi
  code=$(api "$productEndpoint/creator" -o "$out/confetti-after.json" -w '%{http_code}');test "$code" = 200
  jq -e --arg id "$id" --arg n "$name" --argjson p "$price" '(.productId|tostring)==$id and .name==$n and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$p and ((has("storePageEnabled")|not) or .storePageEnabled==false)' "$out/confetti-after.json" >/dev/null
  if ! jq -e 'has("storePageEnabled")' "$out/confetti-after.json" >/dev/null;then echo "EZ_CONFETTI_EXTERNAL_STORE_FIELD_NOT_RETURNED";fi
  echo "EZ_CONFETTI_LIVE $id $price"
fi

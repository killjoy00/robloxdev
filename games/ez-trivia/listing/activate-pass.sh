#!/usr/bin/env bash
# Enable the exact verified cosmetic pass only after this commit has been published.
set -euo pipefail
: "${ROBLOX_API_KEY:?}" "${GH_TOKEN:?}" "${GITHUB_SHA:?}" "${GITHUB_REPOSITORY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_REPOSITORY}" = killjoy00/robloxdev
test "${GITHUB_RUN_ATTEMPT:-}" = 1
manifest=games/ez-trivia/listing/pass-activation-v1.json
u=$(jq -er '.universe_id|select(.=="10780773350")' "$manifest")
p=$(jq -er '.place_id|select(.=="104059448588974")' "$manifest")
id=$(jq -er '.pass_id|strings|select(test("^[1-9][0-9]*$"))' "$manifest")
price=$(jq -er '.price|select(.==99)' "$manifest")
name=$(jq -er '.name|select(.=="Showtime Style Pack")' "$manifest")
description=$(jq -er .pass.description games/ez-trivia/listing/release-v1.json)
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="ez-trivia" and .universe_id==$u and .place_id==$p and .auto_publish==true)' games.json >/dev/null
grep -Fx "return {id=$id,name=\"Showtime Style Pack\"}" games/ez-trivia/src/shared/PassConfig.luau >/dev/null
out=pass-activation-results
mkdir -p "$out"
gh() { curl -fsS --max-time 20 -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$GITHUB_REPOSITORY/$1"; }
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
endpoint="https://apis.roblox.com/game-passes/v1/universes/$u/game-passes/$id"
api() { curl -sS --max-time 40 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
code=$(api "$endpoint/creator" -o "$out/before.json" -w '%{http_code}')
test "$code" = 200
jq -e --arg id "$id" --arg n "$name" --arg desc "$description" '(.gamePassId|tostring)==$id and .name==$n and .description==$desc and (.iconAssetId|tonumber)>0' "$out/before.json" >/dev/null
if jq -e '.isForSale==true' "$out/before.json" >/dev/null; then
  # Idempotence: never alter an already-live pass with unexpected configuration.
  jq -e --argjson price "$price" '(.priceInformation.defaultPriceInRobux // .price)==$price and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/before.json" >/dev/null
else
  jq -e '.isForSale==false' "$out/before.json" >/dev/null
  code=$(api -X PATCH "$endpoint" --form-string "price=$price" --form-string "isForSale=true" --form-string "isManagedPricingEnabled=false" --form-string "isTrialEnabled=false" -o "$out/update.json" -w '%{http_code}')
  if [[ "$code" != 2* ]]; then
    echo "::error::Pass activation HTTP $code";jq -c '{code,message,errors}' "$out/update.json" || true;exit 1
  fi
fi
code=$(api "$endpoint/creator" -o "$out/after.json" -w '%{http_code}')
test "$code" = 200
jq -e --arg id "$id" --arg n "$name" --arg desc "$description" --argjson price "$price" '(.gamePassId|tostring)==$id and .name==$n and .description==$desc and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$price and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/after.json" >/dev/null
echo "SHOWTIME_PASS_LIVE $id $price"
jq -c '{gamePassId,name,isForSale,price:(.priceInformation.defaultPriceInRobux // .price),isManagedPricingEnabled,isTrialEnabled,iconAssetId}' "$out/after.json"

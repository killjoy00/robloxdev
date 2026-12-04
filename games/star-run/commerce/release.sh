#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}" "${GH_TOKEN:?}"
test "$GITHUB_REPOSITORY" = killjoy00/robloxdev
test "$GITHUB_REF" = refs/heads/release/star-run-paint-pass
test "$GITHUB_RUN_ATTEMPT" = 1
m=games/star-run/commerce/request.json
out=commerce-results
mkdir -p "$out"
u=$(jq -er '.universe_id|select(.=="10780526228")' "$m")
p=$(jq -er '.place_id|select(.=="94083437446941")' "$m")
name=$(jq -er '.name|select(.=="Starport Paint Collection")' "$m")
desc=$(jq -er .description "$m")
price=$(jq -er '.price|select(.==99)' "$m")
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="star-run" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
endpoint="https://apis.roblox.com/game-passes/v1/universes/$u/game-passes"
api(){ curl -sS --max-time 40 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
check(){ if [[ "$1" != 2* ]]; then echo "::error::Roblox API HTTP $1"; jq -c '{code,message,errors}' "$2" || true; exit 1; fi; }
readpass(){ local code; code=$(api "$endpoint/$id/creator" -o "$1" -w '%{http_code}'); check "$code" "$1"; jq -e --arg id "$id" --arg n "$name" --arg desc "$desc" '((.gamePassId // .id)|tostring)==$id and .name==$n and .description==$desc' "$1" >/dev/null; }
mode=$(jq -er .mode "$m")
if [[ "$mode" == provision ]]; then
  code=$(api "$endpoint/creator" -o "$out/list.json" -w '%{http_code}');check "$code" "$out/list.json"
  jq -e '(.gamePasses // .data)|type=="array"' "$out/list.json" >/dev/null
  jq -e '((.nextPageToken // .nextPageCursor // "")=="")' "$out/list.json" >/dev/null
  count=$(jq --arg n "$name" '[ (.gamePasses // .data)[]|select(.name==$n)]|length' "$out/list.json")
  if [[ "$count" == 0 ]]; then
    code=$(api -X POST "$endpoint" --form-string "name=$name" --form-string "description=$desc" --form-string "price=$price" --form-string "isForSale=false" --form "imageFile=@$out/pass.png;type=image/png" -o "$out/create.json" -w '%{http_code}')
    check "$code" "$out/create.json"
    id=$(jq -er '(.gamePassId // .id)|tostring|select(test("^[1-9][0-9]*$"))' "$out/create.json")
  elif [[ "$count" == 1 ]]; then
    id=$(jq -er --arg n "$name" '(.gamePasses // .data)[]|select(.name==$n)|(.gamePassId // .id)|tostring|select(test("^[1-9][0-9]*$"))' "$out/list.json")
  else echo "::error::Ambiguous existing pass";exit 1;fi
  readpass "$out/verified.json"
  jq -e '.isForSale==false and (.iconAssetId|tonumber)>0' "$out/verified.json" >/dev/null
  echo "STAR_RUN_PASS_OFF_SALE $id"
elif [[ "$mode" == activate ]]; then
  id=$(jq -er '.pass_id|strings|select(test("^[1-9][0-9]*$"))' "$m")
  sha=$(jq -er '.published_sha|select(test("^[a-f0-9]{40}$"))' "$m")
  run=$(jq -er '.publication_run|numbers' "$m")
  gh(){ curl -fsS --max-time 25 -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$GITHUB_REPOSITORY/$1"; }
  gh "actions/runs/$run" > "$out/publication.json"
  jq -e --arg sha "$sha" '.head_sha==$sha and .head_branch=="main" and .event=="push" and .conclusion=="success"' "$out/publication.json" >/dev/null
  gh "actions/runs/$run/jobs?per_page=100" > "$out/jobs.json"
  jq -e '[.jobs[]|select(.name|startswith("publish (star-run,"))|select(.conclusion=="success" and any(.steps[]?;.name=="Publish registered game place" and .conclusion=="success"))]|length==1' "$out/jobs.json" >/dev/null
  gh "contents/games/star-run/src/shared/CosmeticProduct.luau?ref=$sha" | jq -er .content | base64 -d > "$out/entitlement.luau"
  grep -F "passId=$id," "$out/entitlement.luau" >/dev/null
  readpass "$out/before.json"
  if jq -e '.isForSale==false' "$out/before.json" >/dev/null; then
    code=$(api -X PATCH "$endpoint/$id" --form-string "price=$price" --form-string "isForSale=true" --form-string "isManagedPricingEnabled=false" --form-string "isTrialEnabled=false" -o "$out/update.json" -w '%{http_code}')
    check "$code" "$out/update.json"
  fi
  readpass "$out/verified.json"
  jq -e --argjson price "$price" '.isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$price and .isManagedPricingEnabled==false and .isTrialEnabled==false' "$out/verified.json" >/dev/null
  echo "STAR_RUN_PASS_LIVE $id $price"
else exit 1;fi

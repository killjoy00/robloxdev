#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_REPOSITORY:-}" = killjoy00/robloxdev
u=10780773350;p=104059448588974
base=https://apis.roblox.com
mkdir -p smoke-receipts
failed=0
readapi() {
  local output=$1 url=$2 code
  code=$(curl -sS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$url" -o "$output" -w '%{http_code}') || code=transport_error
  if [[ "$code" != 200 ]];then echo "EZ_METADATA_BLOCKED $(basename "$output") $code";return 1;fi
}
while IFS='|' read -r key id name price;do
  f="smoke-receipts/pass-$key.json"
  if readapi "$f" "$base/game-passes/v1/universes/$u/game-passes/$id/creator" &&
    jq -e --arg id "$id" --arg n "$name" --argjson price "$price" '(.gamePassId|tostring)==$id and .name==$n and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==$price' "$f" >/dev/null;then
    echo "EZ_PASS_METADATA_OK $key $id $price"
  else echo "EZ_PASS_METADATA_UNVERIFIED $key";failed=1;fi
done <<'PASSES'
style|2110738456|Showtime Style Pack|99
neonTrails|2107891386|Neon Trails|29
celebrations|2107939368|Celebration Effects|49
pets|2107459479|Animated Pet Pack|79
vip|2107765444|VIP Contestant Pack|149
PASSES
f=smoke-receipts/confetti.json
if readapi "$f" "$base/developer-products/v2/universes/$u/developer-products/3740193818/creator" &&
  jq -e '(.productId|tostring)=="3740193818" and .name=="Confetti Celebration" and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==19' "$f" >/dev/null;then
  echo "EZ_PRODUCT_METADATA_OK confetti 3740193818 19"
else echo "EZ_PRODUCT_METADATA_UNVERIFIED";failed=1;fi
while IFS='|' read -r key id name;do
  f="smoke-receipts/badge-$key.json"
  # Public badge metadata endpoint, intentionally no credential header.
  code=$(curl -sS --max-time 30 "https://badges.roblox.com/v1/badges/$id" -o "$f" -w '%{http_code}') || code=transport_error
  if [[ "$code" == 200 ]] && jq -e --arg id "$id" --arg n "$name" --arg u "$u" '(.id|tostring)==$id and .name==$n and .enabled==true and (.awardingUniverse.id|tostring)==$u' "$f" >/dev/null;then
    echo "EZ_BADGE_METADATA_OK $key $id"
  else echo "EZ_BADGE_METADATA_UNVERIFIED $key $code";failed=1;fi
done <<'BADGES'
first|2850717790431586|First Show
perfect|2728831870847209|Perfect Ten
team|3182158351785542|Team Champion
stars|3343281350532911|Studio Explorer
arcade|2086476594038696|Arcade Ace
BADGES
f=smoke-receipts/universe.json
if readapi "$f" "$base/cloud/v2/universes/$u" &&
  jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p) and .visibility=="PUBLIC" and .privateServerPriceRobux==49' "$f" >/dev/null;then
  echo "EZ_PRIVATE_SERVER_METADATA_OK public 49"
else echo "EZ_PRIVATE_SERVER_METADATA_UNVERIFIED";failed=1;fi
while IFS='|' read -r key id;do
  f="smoke-receipts/audio-$key.json"
  if readapi "$f" "$base/assets/v1/assets/$id" && jq -e --arg id "$id" '(.assetId|tostring)==$id and .assetType=="Audio"' "$f" >/dev/null;then
    state=$(jq -r '.moderationResult.moderationState // "unknown"' "$f")
    echo "EZ_AUDIO_METADATA $key $id $state"
    if [[ "$state" != Approved ]];then echo "EZ_AUDIO_MODERATION_UNVERIFIED $key $state";failed=1;fi
  else echo "EZ_AUDIO_METADATA_UNVERIFIED $key";failed=1;fi
done <<'AUDIO'
theme|86535509282503
intro|118456953290091
tick|111852638749662
correct|127065095362150
wrong|139629836844043
victory|115406741581367
choose|96091914601841
crowd|95893820673778
lounge|108850333107201
AUDIO
if [[ "$failed" != 0 ]];then echo "EZ_METADATA_INCOMPLETE";exit 1;fi
echo "EZ_LIVE_METADATA_READBACK_PASS"

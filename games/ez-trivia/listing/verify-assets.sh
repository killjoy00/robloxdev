#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
manifest=games/ez-trivia/listing/asset-verification-v1.json
p=$(jq -er '.place_id|select(.=="104059448588974")' "$manifest")
u=$(jq -er '.universe_id|select(.=="10780773350")' "$manifest")
jq -e --arg p "$p" --arg u "$u" '.games[]|select(.id=="ez-trivia" and .place_id==$p and .universe_id==$u)' games.json >/dev/null
jq -e '(.assets|length)==12 and ([.assets[].id]|unique|length)==12' "$manifest" >/dev/null
mkdir -p asset-verification
base=https://apis.roblox.com/assets/v1/assets
pending=0
while IFS=$'\t' read -r name id type; do
    curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/$id" -o "asset-verification/$name.json"
    jq -e --arg id "$id" --arg type "$type" '(.assetId|tostring)==$id and .assetType==$type' "asset-verification/$name.json" >/dev/null
    state=$(jq -r '.moderationResult.moderationState // "unknown"' "asset-verification/$name.json")
    echo "EZ_ASSET_MODERATION $name $id $state"
    if [[ "$state" != Approved ]]; then pending=$((pending+1));fi
done < <(jq -r '.assets[]|[.name,.id,.type]|@tsv' "$manifest")
curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/$p?readMask=icon,previews,description" -o asset-verification/place.json
icon=$(jq -er '.assets[]|select(.name=="listing_icon")|.id' "$manifest")
jq -e --arg icon "assets/$icon" --arg description "$(jq -r .description games/ez-trivia/listing/release-v1.json)" '.icon==$icon and .description==$description' asset-verification/place.json >/dev/null
for name in showdown daily champions; do
    id=$(jq -er --arg n "listing_$name" '.assets[]|select(.name==$n)|.id' "$manifest")
    jq -e --arg asset "assets/$id" 'any(.previews[];.asset==$asset)' asset-verification/place.json >/dev/null
done
echo "EZ_LISTING_READBACK_VERIFIED"
echo "EZ_ASSET_PENDING $pending"

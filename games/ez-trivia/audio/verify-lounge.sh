#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
id=$(jq -er '.asset_id|select(.=="108850333107201")' games/ez-trivia/audio/lounge-receipt.json)
mkdir -p lounge-readback
curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "https://apis.roblox.com/assets/v1/assets/$id" -o lounge-readback/asset.json
jq -e --arg id "$id" '(.assetId|tostring)==$id and .assetType=="Audio"' lounge-readback/asset.json >/dev/null
echo "EZ_LOUNGE_MODERATION $id $(jq -r '.moderationResult.moderationState // "unknown"' lounge-readback/asset.json)"

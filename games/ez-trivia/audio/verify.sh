#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
receipt=games/ez-trivia/audio/import-receipts.json
universe=$(jq -er '.games[]|select(.id=="ez-trivia")|.universe_id' games.json)
place=$(jq -er '.games[]|select(.id=="ez-trivia")|.place_id' games.json)
jq -e --arg u "$universe" --arg p "$place" '.universe_id==$u and .place_id==$p and (.assets|length==8) and ([.assets[].id]|unique|length==8) and all(.assets[].id;test("^[1-9][0-9]*$"))' "$receipt" >/dev/null
mkdir -p trivia-audio-verification
base=https://apis.roblox.com
while IFS=$'\t' read -r name id; do
  curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$id" -o "trivia-audio-verification/$name.json"
  jq -e --arg id "$id" '(.assetId|tostring)==$id and .assetType=="Audio"' "trivia-audio-verification/$name.json" >/dev/null
  echo "TRIVIA_AUDIO_STATUS $name $id $(jq -r '.moderationResult.moderationState // "unknown"' "trivia-audio-verification/$name.json")"
done < <(jq -r '.assets|to_entries[]|[.key,.value.id]|@tsv' "$receipt")
grant=$(jq -cn --arg u "$universe" --argjson assets "$(jq '[.assets[]|{assetId:(.id|tonumber)}]' "$receipt")" '{subjectType:"Universe",subjectId:$u,action:"Use",requests:$assets}')
code=$(curl -sS --max-time 45 -o trivia-audio-verification/grants.json -w '%{http_code}' -X PATCH -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$grant" "$base/asset-permissions-api/v1/assets/permissions")
echo "TRIVIA_AUDIO_VERIFIED_PERMISSION $code"
jq -c '{successAssetIds,errors,error}' trivia-audio-verification/grants.json
test "$code" = 200
jq -e '(.errors // [] | length)==0 and (.successAssetIds|length)==8' trivia-audio-verification/grants.json >/dev/null
echo "All eight original cues verified and granted to EZ Trivia."

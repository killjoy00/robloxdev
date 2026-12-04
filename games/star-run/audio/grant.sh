#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REF:-}" = refs/heads/main
case "${1:-original}" in
  original) receipt=games/star-run/audio/import-receipts.json; expected=10 ;;
  expansion) receipt=games/star-run/audio/expansion-receipts.json; expected=17 ;;
  *) exit 1 ;;
esac
universe=$(jq -er '.games[]|select(.id=="star-run")|.universe_id' games.json)
jq -e --arg u "$universe" --argjson count "$expected" '.universe_id==$u and (.assets|length==$count) and ([.assets[].id]|unique|length==$count) and all(.assets[].id;test("^[1-9][0-9]*$"))' "$receipt" >/dev/null
mkdir -p audio-permission-result
base=https://apis.roblox.com
while IFS=$'\t' read -r name id; do
  curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$id" -o "audio-permission-result/$name.json"
  jq -e --arg id "$id" '(.assetId|tostring)==$id and .assetType=="Audio"' "audio-permission-result/$name.json" >/dev/null
  echo "AUDIO_STATUS $name $id $(jq -r '.moderationResult.moderationState // "unknown"' "audio-permission-result/$name.json")"
done < <(jq -r '.assets|to_entries[]|[.key,.value.id]|@tsv' "$receipt")
grant=$(jq -cn --arg u "$universe" --argjson assets "$(jq '[.assets[]|{assetId:(.id|tonumber)}]' "$receipt")" '{subjectType:"Universe",subjectId:$u,action:"Use",requests:$assets}')
code=$(curl -sS --max-time 45 -o audio-permission-result/grants.json -w '%{http_code}' -X PATCH -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$grant" "$base/asset-permissions-api/v1/assets/permissions")
echo "Audio permission HTTP $code"
jq -c '{successAssetIds,errors,error}' audio-permission-result/grants.json
test "$code" = 200
jq -e --argjson count "$expected" '(.errors // [] | length)==0 and (.successAssetIds|length)==$count' audio-permission-result/grants.json >/dev/null
echo "$expected explicit universe playback grants verified."

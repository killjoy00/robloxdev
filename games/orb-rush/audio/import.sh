#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key missing}"
test "${GITHUB_REF:-}" = refs/heads/orb-rush/arcade-overhaul
test "${GITHUB_RUN_ATTEMPT:-}" = 1
u=10780662936;p=130425295935465
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="orb-rush" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
jq -e '.batch=="orb-audio-v1" and .assets==["lobby","match","rush","pickup","rare","bank","dash","countdown","event","finish"]' games/orb-rush/audio/import-request.json >/dev/null
out=orb-audio-output
base=https://apis.roblox.com
metadata=$(curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$p")
creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' <<< "$metadata")
if [[ -z "$creator" ]]; then
  creator=$(curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u" | jq -ce --arg p "$p" '.data[0] | select((.rootPlaceId|tostring)==$p) | .creator | select(.id>0) | if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end')
fi
test -n "$creator"
echo '{}' > "$out/assets.json"
# Validate all files before creating anything. No retry of create requests.
for name in lobby match rush pickup rare bank dash countdown event finish; do
  test -s "$out/$name.wav"
  test "$(sha256sum "$out/$name.wav" | cut -d' ' -f1)" = "$(jq -er --arg n "$name" '.[$n].sha256' "$out/audio-source.json")"
done
for name in lobby match rush pickup rare bank dash countdown event finish; do
  request=$(jq -cn --arg n "Orb Rush original $name v1" --argjson creator "$creator" '{assetType:"Audio",displayName:$n,description:"Original synthesized Orb Rush score or effect",creationContext:{creator:$creator,expectedPrice:0}}')
  code=$(curl -sS --max-time 60 -o "$out/$name-operation.json" -w '%{http_code}' -H "x-api-key: $ROBLOX_API_KEY" --form "request=$request;type=application/json" --form "fileContent=@$out/$name.wav;type=audio/wav" "$base/assets/v1/assets")
  if [[ "$code" != 2* ]]; then echo "::error::Audio $name HTTP $code"; jq -c '{code,message,error}' "$out/$name-operation.json" || true; exit 1; fi
  op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "$out/$name-operation.json")
  for _ in $(seq 1 30); do
    curl -fsS --max-time 20 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/$op" -o "$out/$name-operation.json"
    if jq -e '.done==true' "$out/$name-operation.json" >/dev/null; then break; fi
    sleep 2
  done
  id=$(jq -er 'select(.done==true and .error==null)|.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "$out/$name-operation.json")
  curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$id" -o "$out/$name-readback.json"
  jq -e --arg id "$id" '(.assetId|tostring)==$id and .assetType=="Audio"' "$out/$name-readback.json" >/dev/null
  state=$(jq -r '.moderationResult.moderationState // "unknown"' "$out/$name-readback.json")
  jq --arg n "$name" --arg id "$id" --arg state "$state" '.+{($n):{id:$id,moderation:$state}}' "$out/assets.json" > "$out/tmp.json"; mv "$out/tmp.json" "$out/assets.json"
  echo "ORB_AUDIO_ASSET $name $id $state"
done
grant=$(jq -cn --arg universe "$u" --argjson assets "$(jq '[.[]|{assetId:(.id|tonumber)}]' "$out/assets.json")" '{subjectType:"Universe",subjectId:$universe,action:"Use",requests:$assets}')
code=$(curl -sS --max-time 45 -o "$out/grants.json" -w '%{http_code}' -X PATCH -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$grant" "$base/asset-permissions-api/v1/assets/permissions")
echo "ORB_AUDIO_PERMISSION_HTTP $code"
jq -c '{successAssetIds,errors,error}' "$out/grants.json" || true
[[ "$code" == 2* ]]
cat "$out/assets.json"

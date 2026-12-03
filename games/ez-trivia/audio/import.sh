#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?shared Roblox key missing}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_RUN_ATTEMPT:-}" = 1
entry=$(jq -ce '.games[] | select(.id=="ez-trivia")' games.json)
universe=$(jq -er '.universe_id' <<< "$entry")
place=$(jq -er '.place_id' <<< "$entry")
test "$universe" = 10780773350
test "$place" = 104059448588974
base=https://apis.roblox.com
metadata=$(curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$place")
creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' <<< "$metadata")
if [[ -z "$creator" ]]; then
  data=$(curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$universe")
  creator=$(jq -ce --arg p "$place" '.data[0] | select((.rootPlaceId|tostring)==$p) | .creator | select(.id>0) | if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end' <<< "$data")
fi
test -n "$creator"
mkdir -p trivia-audio-result
python3 games/ez-trivia/audio/generate.py trivia-audio-result
echo '{}' > trivia-audio-result/assets.json
for name in theme intro tick correct wrong victory choose crowd; do
  request=$(jq -cn --arg n "EZ Trivia $name" --argjson creator "$creator" '{assetType:"Audio",displayName:$n,description:"Original synthesized EZ Trivia game-show cue",creationContext:{creator:$creator,expectedPrice:0}}')
  code=$(curl -sS --max-time 60 -o "trivia-audio-result/$name-operation.json" -w '%{http_code}' -H "x-api-key: $ROBLOX_API_KEY" --form "request=$request" --form "fileContent=@trivia-audio-result/$name.wav;type=audio/wav" "$base/assets/v1/assets")
  if [[ "$code" != 2* ]]; then
    echo "::error::Audio import $name HTTP $code";jq -c '{code,message,error}' "trivia-audio-result/$name-operation.json" || true;exit 1
  fi
  op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "trivia-audio-result/$name-operation.json")
  for _ in $(seq 1 25); do
    curl -fsS --max-time 20 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/$op" -o "trivia-audio-result/$name-operation.json"
    if jq -e '.done==true' "trivia-audio-result/$name-operation.json" >/dev/null; then break; fi
    sleep 2
  done
  id=$(jq -er 'select(.done==true and .error==null)|.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "trivia-audio-result/$name-operation.json")
  state=$(jq -r '.response.moderationResult.moderationState // "unknown"' "trivia-audio-result/$name-operation.json")
  jq --arg n "$name" --arg id "$id" --arg state "$state" '.+{($n):{id:$id,moderation:$state}}' trivia-audio-result/assets.json > trivia-audio-result/tmp.json
  mv trivia-audio-result/tmp.json trivia-audio-result/assets.json
  echo "TRIVIA_AUDIO $name $id $state"
done
grant=$(jq -cn --arg universe "$universe" --argjson assets "$(jq '[.[]|{assetId:(.id|tonumber)}]' trivia-audio-result/assets.json)" '{subjectType:"Universe",subjectId:$universe,action:"Use",requests:$assets}')
code=$(curl -sS --max-time 45 -o trivia-audio-result/grants.json -w '%{http_code}' -X PATCH -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$grant" "$base/asset-permissions-api/v1/assets/permissions")
echo "TRIVIA_AUDIO_PERMISSION HTTP $code"
jq -c '{successAssetIds,errors,error}' trivia-audio-result/grants.json || true
test "${code:0:1}" = 2
cat trivia-audio-result/assets.json

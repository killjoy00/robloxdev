#!/usr/bin/env bash
# Explicit one-time import: no automatic retry of non-idempotent audio creation.
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key missing}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_RUN_ATTEMPT:-}" = 1
case "${1:-original}" in
  original) batch=games/star-run/audio/import-batch.json ;;
  2|3) batch="games/star-run/audio/import-batch-$1.json" ;;
  *) echo "Invalid approved audio batch"; exit 1 ;;
esac
entry=$(jq -ce '.games[] | select(.id=="star-run")' games.json)
universe=$(jq -er '.universe_id' <<< "$entry")
place=$(jq -er '.place_id' <<< "$entry")
jq -e --arg u "$universe" --arg p "$place" '.version==1 and .universe_id==$u and .place_id==$p and (.source_commit|test("^[0-9a-f]{40}$")) and (.assets|length<=10 and length>0)' "$batch" >/dev/null
mkdir -p audio-import-result
base=https://apis.roblox.com
# Use only the existing Star/Run place owner, never a guessed creator.
metadata=$(curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$place")
creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' <<< "$metadata")
if [[ -z "$creator" ]]; then
  data=$(curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$universe")
  creator=$(jq -ce --arg p "$place" '.data[0] | select((.rootPlaceId|tostring)==$p) | .creator | select(.id>0) | if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end' <<< "$data")
fi
test -n "$creator"
echo "Verified existing place creator; uploading only original audio."
source=$(jq -r .source_commit "$batch")
# Download and validate ALL source files before any asset creation.
while IFS=$'\t' read -r name file sha size; do
  [[ "$name" =~ ^[a-z]+$ && "$file" =~ ^[a-z-]+\.(ogg|wav)$ && "$sha" =~ ^[0-9a-f]{40}$ ]]
  curl -fsS --retry 2 --max-time 40 "https://raw.githubusercontent.com/killjoy00/StarRun/$source/assets/audio/$file" -o "audio-import-result/$file"
  test "$(git hash-object "audio-import-result/$file")" = "$sha"
  test "$(wc -c < "audio-import-result/$file" | tr -d ' ')" = "$size"
done < <(jq -r '.assets[]|[.name,.file,.git_blob,(.size|tostring)]|@tsv' "$batch")
echo '{}' > audio-import-result/assets.json
while IFS=$'\t' read -r name file; do
  mime=audio/wav
  if [[ "$file" == *.ogg ]]; then mime=audio/ogg; fi
  request=$(jq -cn --arg name "Star Run $name" --argjson creator "$creator" '{assetType:"Audio",displayName:$name,description:"Original Star Run synthesized music or sound effect",creationContext:{creator:$creator,expectedPrice:0}}')
  echo "Importing $name"
  code=$(curl -sS --max-time 60 -o "audio-import-result/$name-operation.json" -w '%{http_code}' -H "x-api-key: $ROBLOX_API_KEY" --form "request=$request" --form "fileContent=@audio-import-result/$file;type=$mime" "$base/assets/v1/assets")
  if [[ "$code" != 2* ]]; then
    echo "::error::Audio import $name HTTP $code"
    jq -c '{code,message,error}' "audio-import-result/$name-operation.json" || true
    exit 1
  fi
  op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "audio-import-result/$name-operation.json")
  for _ in $(seq 1 25); do
    curl -fsS --max-time 20 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/$op" -o "audio-import-result/$name-operation.json"
    if jq -e '.done==true' "audio-import-result/$name-operation.json" >/dev/null; then break; fi
    sleep 2
  done
  id=$(jq -er 'select(.done==true and .error==null)|.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "audio-import-result/$name-operation.json")
  state=$(jq -r '.response.moderationResult.moderationState // "unknown"' "audio-import-result/$name-operation.json")
  jq --arg n "$name" --arg id "$id" --arg state "$state" '.+{($n):{id:$id,moderation:$state}}' audio-import-result/assets.json > audio-import-result/tmp.json
  mv audio-import-result/tmp.json audio-import-result/assets.json
  echo "AUDIO_ASSET $name $id $state"
done < <(jq -r '.assets[]|[.name,.file]|@tsv' "$batch")
# Grant ONLY this game's universe permission to use these newly created assets.
grant=$(jq -cn --arg universe "$universe" --argjson assets "$(jq '[.[]|{assetId:(.id|tonumber)}]' audio-import-result/assets.json)" '{subjectType:"Universe",subjectId:$universe,action:"Use",requests:$assets}')
code=$(curl -sS --max-time 45 -o audio-import-result/grants.json -w '%{http_code}' -X PATCH -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' --data "$grant" "$base/asset-permissions-api/v1/assets/permissions")
echo "Audio permission HTTP $code"
jq -c '{successAssetIds,errors,error}' audio-import-result/grants.json || true
if [[ "$code" != 2* ]]; then echo "::warning::Assets created; explicit universe permission requires review."; fi
cat audio-import-result/assets.json

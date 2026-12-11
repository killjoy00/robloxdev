#!/usr/bin/env bash
# One explicit branch-scoped original model import. Never publishes a place.
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key unavailable}"
test "${GITHUB_REF:-}" = refs/heads/orb-rush/arcade-overhaul
test "${GITHUB_RUN_ATTEMPT:-}" = 1
p=130425295935465
u=10780662936
jq -e --arg p "$p" --arg u "$u" '.games[]|select(.id=="orb-rush" and .place_id==$p and .universe_id==$u)' games.json >/dev/null
jq -e '.batch=="orb-environment-v4" and .revision==3 and .previous_run==47900827493 and .models==["stadium-arch-low","sky-engine-low","temple-portal-low","reactor-core-low","frost-crystal-low","harbor-crane-low","transit-kiosk","transit-kiosk-low","temple-relic","temple-relic-low","utility-station","utility-station-low"]' games/orb-rush/mesh/environment-request.json >/dev/null
out=orb-environment-output
base=https://apis.roblox.com
metadata=$(curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$p")
creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' <<< "$metadata")
if [[ -z "$creator" ]]; then
  creator=$(curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u" | jq -ce --arg p "$p" '.data[0] | select((.rootPlaceId|tostring)==$p) | .creator | select(.id>0) | if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end')
fi
test -n "$creator"
echo '{}' > "$out/assets.json"
# Validate the entire batch before any irreversible asset creation.
for name in stadium-arch-low sky-engine-low temple-portal-low reactor-core-low frost-crystal-low harbor-crane-low transit-kiosk transit-kiosk-low temple-relic temple-relic-low utility-station utility-station-low; do
  test -s "$out/$name.glb"
  test "$(sha256sum "$out/$name.glb" | cut -d' ' -f1)" = "$(jq -er --arg n "$name" '.[$n].sha256' "$out/geometry.json")"
done
for name in stadium-arch-low sky-engine-low temple-portal-low reactor-core-low frost-crystal-low harbor-crane-low transit-kiosk transit-kiosk-low temple-relic temple-relic-low utility-station utility-station-low; do
  request=$(jq -cn --arg n "Orb Rush $name environment v4" --argjson creator "$creator" '{assetType:"Model",displayName:$n,description:"Original Orb Rush architecture or coarse mesh resolution",creationContext:{creator:$creator,expectedPrice:0}}')
  code=$(curl -sS --max-time 60 -o "$out/$name-operation.json" -w '%{http_code}' -H "x-api-key: $ROBLOX_API_KEY" --form "request=$request;type=application/json" --form "fileContent=@$out/$name.glb;type=model/gltf-binary" "$base/assets/v1/assets")
  if [[ "$code" != 2* ]]; then echo "::error::Model $name creation HTTP $code"; jq -c '{code,message,error}' "$out/$name-operation.json" || true; exit 1; fi
  op=$(jq -er '.path|select(test("^operations/[A-Za-z0-9_-]+$"))' "$out/$name-operation.json")
  for _ in $(seq 1 40); do
    curl -fsS --max-time 20 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/$op" -o "$out/$name-operation.json"
    if jq -e '.done==true' "$out/$name-operation.json" >/dev/null; then break; fi
    sleep 2
  done
  id=$(jq -er 'select(.done==true and .error==null)|.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "$out/$name-operation.json") || { jq -c '{error,done,path}' "$out/$name-operation.json"; exit 1; }
  curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/assets/v1/assets/$id" -o "$out/$name-readback.json"
  jq -e --arg id "$id" '(.assetId|tostring)==$id and .assetType=="Model"' "$out/$name-readback.json" >/dev/null
  state=$(jq -r '.moderationResult.moderationState // "unknown"' "$out/$name-readback.json")
  jq --arg n "$name" --arg id "$id" --arg state "$state" '.+{($n):{id:$id,moderation:$state}}' "$out/assets.json" > "$out/tmp.json"; mv "$out/tmp.json" "$out/assets.json"
  echo "ORB_MESH_ASSET $name $id $state"
done
cat "$out/assets.json"

#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key unavailable}"
test "${GITHUB_REF:-}" = refs/heads/orb-rush/arcade-overhaul
u=10780662936;p=130425295935465
jq -e --arg p "$p" --arg u "$u" '.games[]|select(.id=="orb-rush" and .place_id==$p and .universe_id==$u)' games.json >/dev/null
mkdir -p orb-engine-result
python3 games/orb-rush/tests/engine-probe.py orb-engine-result/combined.luau
jq -n --rawfile script orb-engine-result/combined.luau '{script:$script,timeout:"100s"}' > orb-engine-result/request.json
base=https://apis.roblox.com
code=$(curl -sS --max-time 40 -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' -X POST --data-binary @orb-engine-result/request.json "$base/cloud/v2/universes/$u/places/$p/luau-execution-session-tasks" -o orb-engine-result/task.json -w '%{http_code}')
[[ "$code" == 2* ]] || { echo "ORB_ENGINE_BLOCKED HTTP $code"; jq -c '{code,message,errors}' orb-engine-result/task.json; exit 1; }
path=$(jq -er .path orb-engine-result/task.json)
[[ "$path" == universes/"$u"/places/"$p"/versions/*/luau-execution-sessions/*/tasks/* ]]
echo "ORB_ENGINE_PATH $path"
for _ in $(seq 1 45); do
  curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/cloud/v2/$path?view=FULL" -o orb-engine-result/result.json
  state=$(jq -r .state orb-engine-result/result.json)
  case "$state" in COMPLETE) break;; FAILED|CANCELLED) jq -c '{state,error,output}' orb-engine-result/result.json;exit 1;; esac
  sleep 3
done
jq -c '{state,error,output}' orb-engine-result/result.json
jq -e '.state=="COMPLETE" and (.output|tostring|contains("ORB_POLISH_ENGINE_PASS"))' orb-engine-result/result.json >/dev/null

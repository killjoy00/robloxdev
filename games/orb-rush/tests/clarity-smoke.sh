#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key unavailable}"
case "${GITHUB_REF:-}" in
  refs/heads/orb-rush/clarity-pass|refs/heads/orb-rush/clarity-followup|refs/heads/orb-rush/movement-visibility|refs/heads/orb-rush/gameplay-expansion|refs/heads/orb-rush/arena-identity|refs/heads/orb-rush/distinct-arena-gameplay|refs/heads/orb-rush/visual-restoration|refs/heads/orb-rush/playability-feedback|refs/heads/orb-rush/engineering-closeout|refs/heads/orb-rush/full-match-closeout|refs/heads/orb-rush/first-bank-route-clarity|refs/heads/orb-rush/mode-modules|refs/heads/orb-rush/event-hot-banks) ;;
  *) exit 2;;
esac
u=10780662936;p=130425295935465
jq -e --arg p "$p" --arg u "$u" '.games[]|select(.id=="orb-rush" and .place_id==$p and .universe_id==$u)' games.json >/dev/null
probe="${1:-engine}"
case "$probe" in engine) marker=ORB_POLISH_ENGINE_PASS;; client) marker=ORB_CLIENT_CONTRACT_PASS;; stadium|sky|temple|reactor|frost|harbor) marker=ORB_PLACEMENT_STRESS_PASS;; matches-*) marker=ORB_FULL_MATCH_PASS;; *) exit 2;; esac
mkdir -p "orb-$probe-result"
if [[ "$marker" == ORB_PLACEMENT_STRESS_PASS || "$marker" == ORB_FULL_MATCH_PASS ]]; then
  python3 games/orb-rush/tests/engine-probe.py "orb-$probe-result/combined.luau" "$probe"
else
  python3 "games/orb-rush/tests/$probe-probe.py" "orb-$probe-result/combined.luau"
fi
jq -n --rawfile script orb-$probe-result/combined.luau '{script:$script,timeout:"100s"}' > orb-$probe-result/request.json
base=https://apis.roblox.com
for attempt in 1 2 3; do
  code=$(curl -sS --max-time 40 -D orb-$probe-result/headers.txt -H "x-api-key: $ROBLOX_API_KEY" -H 'Content-Type: application/json' -X POST --data-binary @orb-$probe-result/request.json "$base/cloud/v2/universes/$u/places/$p/luau-execution-session-tasks" -o orb-$probe-result/task.json -w '%{http_code}')
  [[ "$code" == 2* ]] && break
  [[ "$code" == 429 && "$attempt" != 3 ]] || break
  retry=$(awk 'tolower($1)=="retry-after:" {gsub("\\r","",$2);print $2}' orb-$probe-result/headers.txt | tail -1)
  [[ "$retry" =~ ^[0-9]+$ ]] || retry=60
  [[ "$retry" -le 120 ]] || break
  echo "Roblox rate limited; respecting retry interval"
  sleep "$((retry>15?retry:15))"
done
[[ "$code" == 2* ]] || { echo "ORB_ENGINE_BLOCKED HTTP $code"; jq -c '{code,message,errors}' orb-$probe-result/task.json 2>/dev/null || true; exit 1; }
path=$(jq -er .path orb-$probe-result/task.json)
[[ "$path" == universes/"$u"/places/"$p"/versions/*/luau-execution-sessions/*/tasks/* ]]
echo "ORB_ENGINE_PATH $path"
for _ in $(seq 1 45); do
  curl -fsS --max-time 30 -H "x-api-key: $ROBLOX_API_KEY" "$base/cloud/v2/$path?view=FULL" -o orb-$probe-result/result.json
  state=$(jq -r .state orb-$probe-result/result.json)
  case "$state" in COMPLETE) break;; FAILED|CANCELLED) jq -c '{state,error,output}' orb-$probe-result/result.json;exit 1;; esac
  sleep 3
done
jq -c '{state,error,output}' orb-$probe-result/result.json
jq -e --arg marker "$marker" '.state=="COMPLETE" and (.output|tostring|contains($marker))' "orb-$probe-result/result.json" >/dev/null

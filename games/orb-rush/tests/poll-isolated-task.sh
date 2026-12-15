#!/usr/bin/env bash
# Retry only idempotent reads of the already-created isolated task. Never
# resubmit a task on an ambiguous transport error; no save/publish capability.
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key unavailable}"
path="${1:?task path required}"
dir="${2:?result directory required}"
marker="${3:?marker required}"
[[ "$path" == universes/10780662936/places/130425295935465/versions/*/luau-execution-sessions/*/tasks/* ]]
case "$marker" in ORB_POLISH_ENGINE_PASS|ORB_CLIENT_CONTRACT_PASS|ORB_PLACEMENT_STRESS_PASS|ORB_FULL_MATCH_PASS) ;; *) exit 2;; esac
mkdir -p "$dir"
deadline=$((SECONDS+360))
backoff=3
for ((attempt=1;attempt<=100 && SECONDS<deadline;attempt++)); do
  remaining=$((deadline-SECONDS))
  limit=$((remaining<20?remaining:20))
  ((limit>0)) || break
  rm -f "$dir/poll.json" "$dir/poll-headers.txt"
  if code=$(curl -sS --connect-timeout 10 --max-time "$limit" -D "$dir/poll-headers.txt" -H "x-api-key: $ROBLOX_API_KEY" "https://apis.roblox.com/cloud/v2/$path?view=FULL" -o "$dir/poll.json" -w '%{http_code}'); then
    :
  else
    code="transport-$?"
  fi
  delay=3
  case "$code" in
    2??)
      if ! state=$(jq -er '.state | strings' "$dir/poll.json"); then
        echo "ORB_ENGINE_BLOCKED invalid task response"; exit 1
      fi
      mv "$dir/poll.json" "$dir/result.json"
      backoff=3
      case "$state" in
        COMPLETE)
          jq -c '{state,error,output}' "$dir/result.json"
          jq -e --arg marker "$marker" '.state=="COMPLETE" and .error==null and .output.results[0]==$marker' "$dir/result.json" >/dev/null
          exit 0;;
        FAILED|CANCELLED)
          jq -c '{state,error,output}' "$dir/result.json"; exit 1;;
        PENDING|QUEUED|PROCESSING|RUNNING) ;;
        *) echo "ORB_ENGINE_BLOCKED unexpected state $state"; exit 1;;
      esac;;
    transport-*|408|429|500|502|503|504)
      echo "ORB_ENGINE_POLL_RETRY $code (attempt $attempt)"
      delay=$backoff
      backoff=$((backoff<12?backoff*2:15))
      if [[ "$code" == 429 && -f "$dir/poll-headers.txt" ]]; then
        retry=$(awk 'tolower($1)=="retry-after:" {gsub("\\r","",$2);print $2}' "$dir/poll-headers.txt" | tail -1)
        if [[ "$retry" =~ ^[0-9]{1,3}$ ]]; then
          retry=$((10#$retry))
          ((retry<=120)) || { echo "ORB_ENGINE_BLOCKED retry-after exceeds budget"; exit 1; }
          ((retry<=delay)) || delay=$retry
        else
          delay=60
        fi
      fi;;
    *) echo "ORB_ENGINE_BLOCKED poll HTTP $code"; exit 1;;
  esac
  ((SECONDS+delay<deadline)) || break
  sleep "$delay"
done
echo "ORB_ENGINE_POLL_TIMEOUT: no completed result within polling budget"
if [[ -f "$dir/result.json" ]]; then jq -c '{state,error,output}' "$dir/result.json"; fi
exit 1

#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?}" "${GH_TOKEN:?}" "${GITHUB_SHA:?}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_REPOSITORY:-}" = killjoy00/robloxdev
u=10780773350;p=104059448588974;pass=2110738456
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="ez-trivia" and .universe_id==$u and .place_id==$p and .auto_publish==true)' games.json >/dev/null
mkdir -p smoke-receipts
gh() { curl -fsSL --max-time 30 -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' "https://api.github.com/repos/$GITHUB_REPOSITORY/$1"; }
api() { curl -sS --max-time 40 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
base=https://apis.roblox.com
# Existing monetization only: never POST/PATCH a game pass or charge a user.
code=$(api "$base/game-passes/v1/universes/$u/game-passes/$pass/creator" -o smoke-receipts/pass.json -w '%{http_code}')
test "$code" = 200
jq -e --arg pass "$pass" '(.gamePassId|tostring)==$pass and .name=="Showtime Style Pack" and .isForSale==true and (.priceInformation.defaultPriceInRobux // .price)==99' smoke-receipts/pass.json >/dev/null
echo "EZ_PURCHASE_METADATA_VERIFIED $pass 99"
job=""
for _ in $(seq 1 84); do
    gh "actions/workflows/build.yml/runs?branch=main&event=push&head_sha=$GITHUB_SHA&per_page=10" > smoke-receipts/runs.json
    run=$(jq -r --arg sha "$GITHUB_SHA" '[.workflow_runs[]|select(.head_sha==$sha and .event=="push" and .head_branch=="main")]|first|.id // empty' smoke-receipts/runs.json)
    if [[ -n "$run" ]]; then
        gh "actions/runs/$run/jobs?per_page=100" > smoke-receipts/jobs.json
        job=$(jq -r '[.jobs[]|select(.name|startswith("publish (ez-trivia,"))|select(.status=="completed" and .conclusion=="success" and any(.steps[]?;.name=="Publish registered game place" and .conclusion=="success"))]|first|.id // empty' smoke-receipts/jobs.json)
        if [[ -n "$job" ]]; then break;fi
        if jq -e --argjson run "$run" 'any(.workflow_runs[];.id==$run and .status=="completed" and .conclusion!="success")' smoke-receipts/runs.json >/dev/null;then echo "::error::Publication failed";exit 1;fi
    fi
    sleep 5
done
test -n "$job"
gh "actions/jobs/$job/logs" > smoke-receipts/publication.log
rev=$(sed -nE 's/.*Published revision ([0-9]+).*/\1/p' smoke-receipts/publication.log | tail -1)
[[ "$rev" =~ ^[0-9]+$ ]]
echo "EZ_EXACT_PUBLICATION $rev $run"
# Version-specific ephemeral execution: no save, DataStore mutation, or place publishing.
endpoint="$base/cloud/v2/universes/$u/places/$p/versions/$rev/luau-execution-session-tasks"
{ printf 'local MatchChecks=(function()\n'; cat games/ez-trivia/tests/qa/MatchChecks.luau; printf '\nend)()\n'; cat games/ez-trivia/tests/engine-smoke.luau; } > smoke-receipts/combined.luau
jq -n --rawfile script smoke-receipts/combined.luau '{script:$script,timeout:"60s"}' > smoke-receipts/request.json
code=$(api -X POST -H 'Content-Type: application/json' --data-binary @smoke-receipts/request.json "$endpoint" -o smoke-receipts/task.json -w '%{http_code}')
if [[ "$code" == 401 || "$code" == 403 ]]; then
    echo "EZ_ENGINE_SMOKE_BLOCKED HTTP $code (missing Luau execution permission)"
    jq -c '{code,message,errors}' smoke-receipts/task.json
    exit 1
fi
[[ "$code" == 2* ]] || { echo "::error::Engine task HTTP $code";jq -c '{code,message,errors}' smoke-receipts/task.json;exit 1; }
path=$(jq -er .path smoke-receipts/task.json)
# Only follow Roblox's exact target path.
[[ "$path" == universes/"$u"/places/"$p"/versions/"$rev"/luau-execution-sessions/*/tasks/* ]]
for _ in $(seq 1 40); do
    code=$(api "$base/cloud/v2/$path?view=FULL" -o smoke-receipts/result.json -w '%{http_code}')
    if [[ "$code" == 401 || "$code" == 403 ]]; then echo "EZ_ENGINE_SMOKE_BLOCKED HTTP $code (missing task read permission)";exit 1;fi
    test "$code" = 200
    state=$(jq -r .state smoke-receipts/result.json)
    case "$state" in COMPLETE) break;; FAILED|CANCELLED) jq -c '{state,error}' smoke-receipts/result.json;exit 1;; esac
    sleep 3
done
jq -e '.state=="COMPLETE" and (.output|tostring|contains("EZ_ENGINE_SMOKE_PASS")) and (.output|tostring|contains("EZ_COMPLETE_MATCH_RULES_PASS")) and (.output|tostring|contains("EZ_AUDIO_PLAN_PASS")) and (.output|tostring|contains("EZ_GEOMETRY_BUDGET_PASS")) and (.output|tostring|contains("EZ_FIRST_SHOW_GUIDE_PASS")) and (.output|tostring|contains("EZ_WINNER_CEREMONY_ENGINE_PASS"))' smoke-receipts/result.json >/dev/null
echo "EZ_ENGINE_SMOKE_VERIFIED $rev"
jq -c '{state,output}' smoke-receipts/result.json

bash games/ez-trivia/tests/verify-live-metadata.sh

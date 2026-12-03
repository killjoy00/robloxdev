#!/usr/bin/env bash
set -euo pipefail
: "${PLACE_FILE:?missing built place}" "${EXPECTED_PLACE_ID:?missing registered place}"
test -s "$PLACE_FILE"
if [[ "${ROBLOX_PLACE_ID:-}" != "$EXPECTED_PLACE_ID" ]]; then
  echo "::error::Configured place does not match this game registry entry. Refusing to publish."
  exit 1
fi
if [[ -z "$ROBLOX_API_KEY" || -z "$ROBLOX_UNIVERSE_ID" || -z "$ROBLOX_PLACE_ID" ]]; then
  echo "::error::Configure ROBLOX_API_KEY secret and ROBLOX_UNIVERSE_ID / ROBLOX_PLACE_ID variables."
  exit 1
fi
[[ "$ROBLOX_UNIVERSE_ID" =~ ^[0-9]+$ && "$ROBLOX_PLACE_ID" =~ ^[0-9]+$ ]]
if [[ -z "$ROBLOX_PUBLISH_MODE" || "$ROBLOX_PUBLISH_MODE" == assets ]]; then
  request=$(jq -cn --argjson id "$ROBLOX_PLACE_ID" '{assetId:$id,assetType:"Place",published:true}')
  echo "Publishing through Roblox Assets API"
  body=$(mktemp)
  trap 'rm -f "$body"' EXIT
  status=$(curl --silent --show-error --max-time 120 --request PATCH \
    --header "x-api-key: $ROBLOX_API_KEY" --form "request=$request" \
    --form "fileContent="@$PLACE_FILE";type=application/octet-stream" \
    --output "$body" --write-out '%{http_code}' \
    "https://apis.roblox.com/assets/v1/assets/$ROBLOX_PLACE_ID")
  if [[ ! "$status" =~ ^2[0-9][0-9]$ ]]; then
    echo "::error::Roblox Assets API returned HTTP $status"
    jq -r '(.error // .) | [.code, .message] | map(select(. != null) | tostring) | join(": ") | .[0:400]' "$body" || true
    exit 1
  fi
  op=$(jq -er '.path | select(test("^operations/[A-Za-z0-9_-]+$"))' "$body")
  echo "Roblox accepted the upload; checking publication status."
  for i in $(seq 1 40); do
    sleep 5
    response=$(curl --fail-with-body --silent --show-error --max-time 20 \
      --header "x-api-key: $ROBLOX_API_KEY" "https://apis.roblox.com/assets/v1/$op")
    if jq -e '.done == true' <<< "$response" >/dev/null; then
      if ! jq -e '.error == null and .response.isPublished == true' <<< "$response" >/dev/null; then
        echo "::error::Roblox operation completed without a published revision"
        jq -r '(.error // {}) | [.code, .message] | map(select(. != null) | tostring) | join(": ") | .[0:400]' <<< "$response"
        exit 1
      fi
      jq -e --arg id "$ROBLOX_PLACE_ID" '.response.path == ("assets/" + $id) and (.response.revisionId | tostring | test("^[0-9]+$"))' <<< "$response" >/dev/null
      echo "Published revision $(jq -r '.response.revisionId' <<< "$response")"
      echo "Test place: https://www.roblox.com/games/$ROBLOX_PLACE_ID"
      exit 0
    fi
  done
  echo "::error::Publication operation did not complete."
  exit 1
elif [[ "$ROBLOX_PUBLISH_MODE" == universe ]]; then
  response=$(curl --fail-with-body --silent --show-error --max-time 120 --request POST \
    --header "x-api-key: $ROBLOX_API_KEY" --header 'Content-Type: application/octet-stream' \
    --data-binary @"$PLACE_FILE" \
    "https://apis.roblox.com/universes/v1/$ROBLOX_UNIVERSE_ID/places/$ROBLOX_PLACE_ID/versions?versionType=Published")
  version=$(jq -er '.versionNumber | select(. != null)' <<< "$response")
  echo "Published place version $version"
else
  echo "::error::ROBLOX_PUBLISH_MODE must be universe or assets."
  exit 1
fi
echo "Test place: https://www.roblox.com/games/$ROBLOX_PLACE_ID"

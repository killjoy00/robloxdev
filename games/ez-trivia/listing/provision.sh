#!/usr/bin/env bash
set -euo pipefail
: "${ROBLOX_API_KEY:?shared key missing}"
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_RUN_ATTEMPT:-}" = 1
mode=${1:?listing or pass}
manifest=games/ez-trivia/listing/release-v1.json
entry=$(jq -ce '.games[]|select(.id=="ez-trivia")' games.json)
u=$(jq -er '.universe_id' <<< "$entry"); p=$(jq -er '.place_id' <<< "$entry")
test "$u" = 10780773350;test "$p" = 104059448588974
jq -e --arg u "$u" --arg p "$p" '.universe_id==$u and .place_id==$p' "$manifest" >/dev/null
base=https://apis.roblox.com
out=listing-results
mkdir -p "$out"
api() { curl -sS --max-time 60 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
check() {
  local code=$1 file=$2
  if [[ "$code" != 2* ]]; then
    echo "::error::Roblox HTTP $code for $(basename "$file")"
    jq -c '{code,message,error,errors}' "$file" || true
    return 1
  fi
}
poll() {
  local file=$1 op
  if jq -e '.path|strings|test("^operations/[A-Za-z0-9_-]+$")' "$file" >/dev/null 2>&1; then
    op=$(jq -r .path "$file")
    for _ in $(seq 1 35); do
      api "$base/assets/v1/$op" -o "$file"
      if jq -e '.done==true' "$file" >/dev/null; then
        jq -e '.error==null' "$file" >/dev/null;return
      fi
      sleep 2
    done
    echo "::error::Asset operation timed out";return 1
  fi
}
if [[ "$mode" == listing ]]; then
  code=$(api "$base/assets/v1/assets/$p?readMask=icon,previews,description,creationContext" -o "$out/before.json" -w '%{http_code}')
  check "$code" "$out/before.json"
  creator=$(jq -c '(.creationContext.creator // .creator // {}) | if (.userId|tostring|test("^[1-9][0-9]*$")) then {userId:.userId} elif (.groupId|tostring|test("^[1-9][0-9]*$")) then {groupId:.groupId} else empty end' "$out/before.json")
  if [[ -z "$creator" ]]; then
    data=$(curl -fsS --max-time 30 "https://games.roblox.com/v1/games?universeIds=$u")
    creator=$(jq -ce --arg p "$p" '.data[0] | select((.rootPlaceId|tostring)==$p) | .creator | select(.id>0) | if .type=="User" then {userId:.id} elif .type=="Group" then {groupId:.id} else empty end' <<< "$data")
  fi
  test -n "$creator"
  jq -e '(.previews // [])|type=="array" and length<=7' "$out/before.json" >/dev/null
  echo '{}' > "$out/images.json"
  for name in icon showdown daily champions; do
    request=$(jq -cn --arg name "EZ Trivia Showtime $name" --argjson creator "$creator" '{assetType:"Image",displayName:$name,description:"Original illustrated EZ Trivia Showtime listing artwork",creationContext:{creator:$creator,assetPrivacy:"OpenUse",expectedPrice:0}}')
    code=$(api "$base/assets/v1/assets" --form "request=$request;type=application/json" --form "fileContent=@listing-art/$name.png;type=image/png" -o "$out/$name.json" -w '%{http_code}')
    check "$code" "$out/$name.json";poll "$out/$name.json"
    id=$(jq -er '.response.assetId|tostring|select(test("^[1-9][0-9]*$"))' "$out/$name.json")
    state=$(jq -r '.response.moderationResult.moderationState // "unknown"' "$out/$name.json")
    jq --arg n "$name" --arg id "$id" --arg status "$state" '.+{($n):{id:$id,moderation:$status}}' "$out/images.json" > "$out/temp.json";mv "$out/temp.json" "$out/images.json"
    echo "SHOWTIME_IMAGE $name $id $state"
  done
  icon=$(jq -er .icon.id "$out/images.json")
  previews=$(jq -cn --slurpfile m "$manifest" --slurpfile a "$out/images.json" --slurpfile old "$out/before.json" '[ $m[0].previews[] | {asset:("assets/"+$a[0][(.file|sub("\\.png$";""))].id),altText:.altText} ] + ($old[0].previews // []) | unique_by(.asset) as $unused | [ $m[0].previews[] | {asset:("assets/"+$a[0][(.file|sub("\\.png$";""))].id),altText:.altText} ] as $new | $new + [ ($old[0].previews // [])[] | select(.asset as $asset | all($new[];.asset!=$asset)) ]')
  request=$(jq -cn --arg id "$p" --arg icon "assets/$icon" --argjson previews "$previews" --arg desc "$(jq -r .description "$manifest")" '{assetId:$id,icon:$icon,previews:$previews,description:$desc}')
  code=$(api -X PATCH "$base/assets/v1/assets/$p?updateMask=icon,previews,description" --form "request=$request;type=application/json" -o "$out/update.json" -w '%{http_code}')
  check "$code" "$out/update.json";poll "$out/update.json"
  code=$(api "$base/assets/v1/assets/$p?readMask=icon,previews,description" -o "$out/after.json" -w '%{http_code}')
  check "$code" "$out/after.json"
  jq -e --arg icon "assets/$icon" --argjson previews "$previews" --arg desc "$(jq -r .description "$manifest")" '.icon==$icon and .previews==$previews and .description==$desc' "$out/after.json" >/dev/null
  echo "SHOWTIME_LISTING_VERIFIED icon, ordered previews, place description"
elif [[ "$mode" == pass ]]; then
  endpoint="$base/game-passes/v1/universes/$u/game-passes"
  name=$(jq -r .pass.name "$manifest");description=$(jq -r .pass.description "$manifest");price=$(jq -r .pass.price "$manifest")
  code=$(api "$endpoint/creator" -o "$out/pass-before.json" -w '%{http_code}')
  check "$code" "$out/pass-before.json"
  jq -e '(.gamePasses // .data // null)|type=="array"' "$out/pass-before.json" >/dev/null
  jq -e '(.nextPageToken // .nextPageCursor // "")==""' "$out/pass-before.json" >/dev/null
  count=$(jq --arg n "$name" '[ (.gamePasses // .data)[]|select(.name==$n)]|length' "$out/pass-before.json")
  if [[ "$count" == 0 ]]; then
    code=$(api -X POST "$endpoint" --form-string "name=$name" --form-string "description=$description" --form-string "price=$price" --form-string "isForSale=false" --form "imageFile=@listing-art/pass.png;type=image/png" -o "$out/pass-create.json" -w '%{http_code}')
    check "$code" "$out/pass-create.json"
    id=$(jq -er '(.gamePassId // .id)|tostring|select(test("^[1-9][0-9]*$"))' "$out/pass-create.json")
  elif [[ "$count" == 1 ]]; then
    id=$(jq -er --arg n "$name" '(.gamePasses // .data)[]|select(.name==$n)|(.gamePassId // .id)|tostring|select(test("^[1-9][0-9]*$"))' "$out/pass-before.json")
  else echo "::error::Ambiguous matching passes";exit 1
  fi
  code=$(api "$endpoint/$id/creator" -o "$out/pass-after.json" -w '%{http_code}')
  check "$code" "$out/pass-after.json"
  jq -e --arg n "$name" --arg id "$id" '(.gamePassId // .id|tostring)==$id and .name==$n and .isForSale==false' "$out/pass-after.json" >/dev/null
  echo "SHOWTIME_PASS_ID $id OFF_SALE"
  jq -c '{id:(.gamePassId // .id),name,price,isForSale}' "$out/pass-after.json"
else exit 1
fi

#!/usr/bin/env bash
# Exact Deep Trouble Home rotation only. Never upload detail assets or change passes.
set -euo pipefail
: "${ROBLOX_API_KEY:?}"
test "${GITHUB_REPOSITORY:-}" = killjoy00/robloxdev
test "${GITHUB_REF:-}" = refs/heads/main
test "${GITHUB_RUN_ATTEMPT:-}" = 1
u=10780662763;p=111700655370661
m=games/under-pressure/listing/home-retry-v1.json
jq -e --arg u "$u" --arg p "$p" '.universe_id==$u and .place_id==$p and .source_run==47485216911 and (.approved_source_assets|keys|sort)==["choice","harbor","rescue"]' "$m" >/dev/null
jq -e --arg u "$u" --arg p "$p" '.games[]|select(.id=="under-pressure" and .universe_id==$u and .place_id==$p)' games.json >/dev/null
base=https://apis.roblox.com;endpoint="$base/thumbnail-personalization-api/v1/universes/$u";out=home-results;mkdir -p "$out"
api(){ curl -sS --max-time 45 -H "x-api-key: $ROBLOX_API_KEY" "$@"; }
readapi(){ local file=$1;shift;local code;code=$(api "$@" -o "$file" -w '%{http_code}');if [[ "$code" != 2* ]];then echo "DT_HOME_BLOCKED HTTP $code";jq -c '{code,message,error,errors}' "$file" || true;exit 1;fi; }
readapi "$out/universe.json" "$base/cloud/v2/universes/$u"
jq -e --arg u "$u" --arg p "$p" '.path==("universes/"+$u) and .rootPlace==("universes/"+$u+"/places/"+$p)' "$out/universe.json" >/dev/null
readapi "$out/detail.json" "$base/assets/v1/assets/$p?readMask=icon,previews,description"
for key in choice harbor rescue;do
  asset=$(jq -er --arg k "$key" '.approved_source_assets[$k]' "$m")
  jq -e --arg asset "assets/$asset" 'any(.previews[];.asset==$asset)' "$out/detail.json" >/dev/null
  readapi "$out/$key-approved.json" "$base/assets/v1/assets/$asset"
  jq -e '.moderationResult.moderationState=="Approved"' "$out/$key-approved.json" >/dev/null
done
readapi "$out/home-before.json" "$endpoint/thumbnails"
readapi "$out/active-before.json" "$endpoint/personalization?status=Active"
echo "DT_HOME_READBACK_BEFORE";jq -c . "$out/home-before.json";jq -c . "$out/active-before.json"
# Preserve the existing configuration identifier and statistics.
jq -e '(.personalizedConfigs // .configurations)|type=="array" and length<=1' "$out/active-before.json" >/dev/null
jq -e '(.nextCursor // .nextPageToken // .nextPageCursor // "")==""' "$out/home-before.json" >/dev/null
echo '[]' > "$out/home-ids.json"
for key in choice harbor rescue;do
  asset=$(jq -er --arg k "$key" '.approved_source_assets[$k]' "$m")
  # Roblox may already have an entry for a previously uploaded approved detail asset.
  id=$(jq -r --arg a "$asset" '[..|objects|select((.assetId? // ""|tostring)==$a)|.homepageThumbnailId? // empty|tostring]|unique|if length==1 then .[0] elif length==0 then "" else error("ambiguous existing thumbnail") end' "$out/home-before.json")
  if [[ -z "$id" ]];then
    # Recover the already-started choice upload from the previous immutable CI receipt.
    # The API now returns a signed opaque token containing dots, not a raw GUID.
    if [[ -f "prior-home/$key-upload.json" ]]; then
      cp "prior-home/$key-upload.json" "$out/$key-upload.json"
      echo "DT_HOME_RESUME $key"
    else
      readapi "$out/$key-upload.json" -X POST "$endpoint/thumbnails/uploads" --form "files=@launch-art/$key.png"
    fi
    op=$(jq -er --arg name "$key.png" '.fileToOperationIdDict[$name]|strings|select(length>0 and length<2048)' "$out/$key-upload.json")
    [[ "$op" =~ ^[A-Za-z0-9_.-]+$ ]]
    for _ in $(seq 1 35);do
      readapi "$out/$key-status.json" --get "$endpoint/thumbnails/uploads/status" --data-urlencode "operationIds=$op"
      id=$(jq -r '.uploadThumbnailStatusDict // {}|to_entries|if length==1 then .[0].value.homepageThumbnailId // empty else empty end|tostring' "$out/$key-status.json")
      if jq -e '.uploadStatus=="Finished" or .uploadStatus==2' "$out/$key-status.json" >/dev/null && [[ -n "$id" ]];then break;fi
      sleep 2
    done
    jq -e '(.uploadStatus=="Finished" or .uploadStatus==2) and ([.uploadThumbnailStatusDict[]|select(.homepageThumbnailId!=null and (.moderationStatus=="Approved" or .moderationStatus==null))]|length==1)' "$out/$key-status.json" >/dev/null
    echo "DT_HOME_UPLOADED $key $id"
  else echo "DT_HOME_REUSED $key $id";fi
  [[ "$id" =~ ^[A-Za-z0-9_.-]+$ ]]
  jq --arg id "$id" '.+[$id]' "$out/home-ids.json" > "$out/temp.json";mv "$out/temp.json" "$out/home-ids.json"
done
jq -e 'length==3 and (unique|length)==3' "$out/home-ids.json" >/dev/null
readapi "$out/home-after.json" "$endpoint/thumbnails"
jq -c . "$out/home-after.json"
ids=$(cat "$out/home-ids.json")
jq -e --argjson ids "$ids" '[..|objects|.homepageThumbnailId? // empty|tostring] as $present | all($ids[];. as $id|($present|index($id))!=null)' "$out/home-after.json" >/dev/null
active=$(jq -r '(.personalizedConfigs // .configurations)|first|.id // empty' "$out/active-before.json")
# Preserve an already active, verified video thumbnail if present (no new video upload).
# Preserve prior active ID(s) with explicitly identified video metadata, up to the max five.
ids=$(jq -cn --argjson ids "$ids" --slurpfile before "$out/active-before.json" --slurpfile available "$out/home-after.json" '
  [($before[0].personalizedConfigs // $before[0].configurations)[]|.homepageThumbnailIds[]?|tostring] as $old |
  [$available[0]|..|objects|select((.mediaType? // .thumbnailType? // .assetType? // ""|ascii_downcase)=="video")|.homepageThumbnailId?|select(.!=null)|tostring|select(. as $v|$old|index($v)!=null)] as $videos |
  ($videos+$ids)|reduce .[] as $v ([];if index($v)==null then .+[$v] else . end)|if length<=5 then . else error("active video capacity") end')
if [[ -n "$active" ]];then route=update;body=$(jq -cn --arg id "$active" --argjson ids "$ids" '{id:$id,homepageThumbnailIds:$ids}');else route=create;body=$(jq -cn --argjson ids "$ids" '{homepageThumbnailIds:$ids}');fi
readapi "$out/update.json" -X POST "$endpoint/personalization/$route" -H "Content-Type: application/json" --data-binary "$body"
readapi "$out/active-after.json" "$endpoint/personalization?status=Active"
jq -e --argjson ids "$ids" --arg old "$active" '(.personalizedConfigs // .configurations)|length==1 and ((.[0].homepageThumbnailIds|map(tostring)|sort)==($ids|sort)) and ($old=="" or (.[0].id|tostring)==$old)' "$out/active-after.json" >/dev/null
echo "DT_HOME_ACTIVE_VERIFIED $ids";jq -c . "$out/active-after.json"

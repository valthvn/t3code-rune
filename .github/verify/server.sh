#!/usr/bin/env bash
# Real bundled server: key routes, Gemini listed, and a dummy key refused by Google.
set -euo pipefail
token=$(curl -sf "$T3_URL/oauth/token" --data-urlencode grant_type=urn:ietf:params:oauth:grant-type:token-exchange \
  --data-urlencode "subject_token=$T3_TOKEN" --data-urlencode subject_token_type=urn:t3:params:oauth:token-type:environment-bootstrap \
  --data-urlencode requested_token_type=urn:ietf:params:oauth:token-type:access_token \
  --data-urlencode client_label=ci --data-urlencode client_device_type=desktop | jq -r .access_token)
auth="authorization: Bearer $token"; base=$T3_URL/api/voice/cloud
curl -sf -H "$auth" "$base/keys" | tee /dev/stderr | jq -e '.gemini == false'
curl -sf -H "$auth" -H 'content-type: application/json' -d '{"key":"not-a-real-key"}' "$base/gemini/key"
curl -sf -H "$auth" "$base/keys" | tee /dev/stderr | jq -e '.gemini == true'
node -e '
const o=Buffer.from(JSON.stringify({speechLanguage:"fr",speechTranslateToEnglish:false,speechCustomWords:[],speechRemoveFillerWords:true,speechSilenceFiltering:true}));
const h=Buffer.alloc(4);h.writeUInt32LE((o.length|0x80000000)>>>0);
process.stdout.write(Buffer.concat([h,o,Buffer.alloc(32000)]))' > /tmp/body
curl -s -H "$auth" -H 'content-type: application/octet-stream' --data-binary @/tmp/body "$base/gemini/transcribe" | tee /dev/stderr | jq -e '.provider == "gemini" and .reason == "rejected-key"'

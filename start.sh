#!/bin/sh
# Starts the app on 127.0.0.1:3100, the Instagram renderer worker (separate process, real Chrome per request) and the gate on $PORT.
# If the app or the gate exits, the container exits so the host restarts it. The renderer is restarted in place.
cd /app
node scripts/check-worker.mjs || exit 1
# Instagram/social reading goes to the external renderer (LUGAR_IG_RENDERER_URL + LUGAR_IG_RENDERER_SECRET, a Cloudflare tunnel to a sandbox). No Chrome in this container: Render free (512MB, 0.1 CPU) cannot run it.
NODE_OPTIONS=--max-old-space-size=380 npx next start -p 3100 -H 127.0.0.1 &
APP=$!
node --max-old-space-size=60 hosting/gate.mjs &
GATE=$!
trap 'kill $APP $GATE 2>/dev/null' TERM INT
wait -n $APP $GATE 2>/dev/null || wait
kill $APP $GATE 2>/dev/null
exit 1

#!/bin/sh
# Starts the app on 127.0.0.1:3100, the Instagram renderer worker (separate process, real Chrome per request) and the gate on $PORT.
# If the app or the gate exits, the container exits so the host restarts it. The renderer is restarted in place.
cd /app
node scripts/check-worker.mjs || exit 1
export LUGAR_IG_RENDERER_SOCKET=/tmp/lugar-renderer.sock
( while true; do
    NODE_OPTIONS=--max-old-space-size=100 LUGAR_RENDERER_LIVE=1 LUGAR_RENDERER_RENDER_MS=40000 node node_modules/tsx/dist/cli.mjs renderer/worker.mts "$LUGAR_IG_RENDERER_SOCKET"
    sleep 3
  done ) &
NODE_OPTIONS=--max-old-space-size=300 npx next start -p 3100 -H 127.0.0.1 &
APP=$!
node --max-old-space-size=60 hosting/gate.mjs &
GATE=$!
trap 'kill $APP $GATE 2>/dev/null' TERM INT
wait -n $APP $GATE 2>/dev/null || wait
kill $APP $GATE 2>/dev/null
exit 1

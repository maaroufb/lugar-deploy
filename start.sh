#!/bin/sh
# Starts the app on 127.0.0.1:3100 and the gate on $PORT. If either exits, the container exits so the host restarts it.
cd /app
node scripts/check-worker.mjs || exit 1
npx next start -p 3100 -H 127.0.0.1 &
APP=$!
node hosting/gate.mjs &
GATE=$!
trap 'kill $APP $GATE 2>/dev/null' TERM INT
wait -n $APP $GATE 2>/dev/null || wait
kill $APP $GATE 2>/dev/null
exit 1

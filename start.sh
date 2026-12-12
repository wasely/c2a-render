#!/bin/bash
# Gateway + Cloudflare tunnel in one container. If either exits, the container exits and Render restarts it.
set -u
if [ -n "${C2A_SEED_B64:-}" ]; then
  umask 077; mkdir -p /run/c2a; echo "$C2A_SEED_B64" | base64 -d > /run/c2a/seed
  export C2A_SEED_FILE=/run/c2a/seed
fi
export GIT_COMMIT=$(cat /app/COMMIT 2>/dev/null)
node src/server.ts &
if [ -n "${TUNNEL_TOKEN:-}" ]; then cloudflared tunnel --no-autoupdate run & fi
# Render's free plan sleeps a service after 15 minutes without requests to its public address, and tunnel
# traffic does not count. A request to our own onrender.com address goes out and comes back in through
# Render's edge, so it does count: ping it every 4 minutes.
if [ -n "${RENDER_EXTERNAL_URL:-}" ]; then
  ( sleep 60; while true; do curl -fsS -m 30 -o /dev/null "$RENDER_EXTERNAL_URL/health" || true; sleep 240; done ) &
fi
wait -n
echo "a process exited; stopping so Render restarts the container"
exit 1

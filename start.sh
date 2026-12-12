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
wait -n
echo "a process exited; stopping so Render restarts the container"
exit 1

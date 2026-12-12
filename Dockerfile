# Builds the memecoinapi / crypto2api gateway for Render's free plan.
# The gateway code lives in a private repo; it is cloned at build time with a read-only deploy key
# passed in as the DEPLOY_KEY_B64 environment variable (Render hands env vars to the build as args).
# The key never reaches the final image: it is only in the throwaway build stage.
FROM node:24-bookworm-slim AS build
ARG DEPLOY_KEY_B64
ARG C2A_REF=main
RUN apt-get update -qq && apt-get install -y -qq git openssh-client ca-certificates >/dev/null
COPY COMMIT /COMMIT
RUN mkdir -p /root/.ssh && echo "$DEPLOY_KEY_B64" | base64 -d > /root/.ssh/id && chmod 600 /root/.ssh/id \
 && GIT_SSH_COMMAND="ssh -i /root/.ssh/id -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new" \
    git clone -q --depth 50 --branch "$C2A_REF" git@github.com:wasely/crypto2api.git /src \
 && (c=$(cat /COMMIT); [ -z "$c" ] || [ "$c" = latest ] || git -C /src checkout -q "$c") \
 && git -C /src rev-parse HEAD > /src/api/COMMIT \
 && rm -rf /root/.ssh
WORKDIR /src/api
RUN npm ci --omit=dev --no-audit --no-fund

FROM node:24-bookworm-slim
RUN apt-get update -qq && apt-get install -y -qq ca-certificates curl >/dev/null \
 && curl -fsSL -o /usr/local/bin/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
 && chmod +x /usr/local/bin/cloudflared && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/api /app
COPY start.sh /start.sh
WORKDIR /app
ENV NODE_ENV=production PORT=4800 HOST=0.0.0.0
EXPOSE 4800
CMD ["bash", "/start.sh"]

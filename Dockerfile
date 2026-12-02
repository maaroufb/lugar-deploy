# syntax=docker/dockerfile:1.7
# Hosted private test environment for Lugar (test mode only). The product source lives in the private repo maaroufb/lugar;
# this public repo holds only hosting glue (no product code, no secrets). The build reads main with the build secret GIT_AUTH_TOKEN.
FROM node:22-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates python3 python3-pip python3-lxml && rm -rf /var/lib/apt/lists/* \
 && (pip install --no-cache-dir --break-system-packages trafilatura || true)
# The private repo is read with the host env var GIT_AUTH_TOKEN, mounted as the Render build secret _env, so the token never shows in a command or the build log.
# Docker caches this layer by its text. BUILD_ID is a host env var passed as a build arg; changing it forces a fresh clone of main (redeploy = change BUILD_ID).
ARG LUGAR_REF=main
ARG BUILD_ID=0
RUN --mount=type=secret,id=_env,dst=/etc/secrets/.env echo "build $BUILD_ID" && TOKEN="$(grep '^GIT_AUTH_TOKEN=' /etc/secrets/.env | cut -d= -f2- | tr -d "\"'")" && git -c http.extraheader="Authorization: Basic $(printf 'x-access-token:%s' "$TOKEN" | base64 -w0)" clone --depth 1 --branch "$LUGAR_REF" https://github.com/maaroufb/lugar.git /app && rm -rf /app/.git
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
RUN npm ci --no-audit --no-fund && npm run build && npm prune --omit=dev
COPY gate.mjs start.sh /app/hosting/
ENV NODE_ENV=production NODE_OPTIONS=--max-old-space-size=380
EXPOSE 10000
CMD ["sh", "/app/hosting/start.sh"]

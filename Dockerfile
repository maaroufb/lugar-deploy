# Hosted private test environment for Lugar (test mode only). The product source lives in the private repo maaroufb/lugar;
# this public repo holds only hosting glue (no product code, no secrets).
FROM node:22-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates python3 python3-pip python3-lxml chromium fonts-liberation util-linux && rm -rf /var/lib/apt/lists/* \
 && (pip install --no-cache-dir --break-system-packages trafilatura || true)
# GIT_AUTH_TOKEN is a Render env var passed as a build arg. It is TEMPORARY: revoke the token after the build works.
# BUILD_ID busts the layer cache so a redeploy re-clones main (or use Clear build cache & deploy).
ARG GIT_AUTH_TOKEN
ARG LUGAR_REF=main
ARG BUILD_ID=0
RUN echo "build $BUILD_ID" && git -c http.extraheader="Authorization: Basic $(printf 'x-access-token:%s' "$GIT_AUTH_TOKEN" | base64 -w0)" clone -q --depth 1 --branch "$LUGAR_REF" https://github.com/maaroufb/lugar.git /app && rm -rf /app/.git
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
# No npm prune: the Instagram renderer worker runs through tsx and playwright-core, which are dev dependencies.
RUN npm ci --no-audit --no-fund && npm run build
COPY gate.mjs start.sh /app/hosting/
ENV NODE_ENV=production CHROME=/usr/bin/chromium
EXPOSE 10000
CMD ["sh", "/app/hosting/start.sh"]

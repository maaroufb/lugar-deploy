# syntax=docker/dockerfile:1.7
# Hosted private test environment for Lugar (test mode only). The product source lives in the private repo maaroufb/lugar;
# this public repo holds only hosting glue (no product code, no secrets). The build reads main with the build secret GIT_AUTH_TOKEN.
FROM node:22-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates python3 python3-pip python3-lxml && rm -rf /var/lib/apt/lists/* \
 && (pip install --no-cache-dir --break-system-packages trafilatura || true)
# Git ADD: BuildKit resolves the branch to a commit, so the layer (and every layer after it) rebuilds whenever main moves.
# The private repo is read with the build secret GIT_AUTH_TOKEN (a host env var). It never appears in a command line or the build log.
ARG LUGAR_REF=main
ADD https://github.com/maaroufb/lugar.git#${LUGAR_REF} /app
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
RUN npm ci --no-audit --no-fund && npm run build && npm prune --omit=dev
COPY gate.mjs start.sh /app/hosting/
ENV NODE_ENV=production NODE_OPTIONS=--max-old-space-size=380
EXPOSE 10000
CMD ["sh", "/app/hosting/start.sh"]

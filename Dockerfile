# Hosted private test environment for Lugar (test mode only). The product source lives in the private repo maaroufb/lugar;
# this public repo holds only hosting glue (no product code, no secrets). The build clones main with GH_TOKEN (a build env var on the host).
FROM node:22-slim
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates python3 python3-pip python3-lxml && rm -rf /var/lib/apt/lists/* \
 && (pip install --no-cache-dir --break-system-packages trafilatura || true)
ARG GH_TOKEN
ARG LUGAR_REF=main
RUN git -c http.extraheader="Authorization: Basic $(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)" clone --depth 1 --branch "$LUGAR_REF" https://github.com/maaroufb/lugar.git /app && rm -rf /app/.git
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
RUN npm ci --no-audit --no-fund && npm run build && npm prune --omit=dev
COPY gate.mjs start.sh /app/hosting/
ENV NODE_ENV=production NODE_OPTIONS=--max-old-space-size=380
EXPOSE 10000
CMD ["sh", "/app/hosting/start.sh"]

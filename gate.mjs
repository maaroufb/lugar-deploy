// Private-preview gate + edge proxy for the hosted Lugar test environment.
// Listens on $PORT, forwards to the Next server on 127.0.0.1:3100.
// 1. HTTP Basic auth (password in LUGAR_GATE_PASSWORD) on everything except /healthz and /api/hooks/ (payment-provider webhooks, which verify their own signatures).
// 2. Acts as the trusted edge the app expects: overwrites x-real-ip and x-lugar-edge on every request, so a client-supplied value never reaches the app.
import http from "node:http";
import { timingSafeEqual, createHash } from "node:crypto";
const PORT = Number(process.env.PORT || 10000), UP = 3100;
const PW = process.env.LUGAR_GATE_PASSWORD || "", PW2 = process.env.LUGAR_GATE_PASSWORD_2 || "", EDGE = process.env.LUGAR_EDGE_SECRET || "";
if (PW.length < 12) { console.error("LUGAR_GATE_PASSWORD missing or too short"); process.exit(1); }
const h = (s) => createHash("sha256").update(s).digest();
const fails = new Map();
const okAuth = (hdr) => {
  if (!hdr || !hdr.startsWith("Basic ")) return false;
  const given = Buffer.from(hdr.slice(6), "base64").toString("utf8"); const i = given.indexOf(":");
  const pass = i < 0 ? given : given.slice(i + 1);
  return timingSafeEqual(h(pass), h(PW)) || (PW2.length >= 12 && timingSafeEqual(h(pass), h(PW2)));
};
const clientIp = (req) => { const x = String(req.headers["x-forwarded-for"] || "").split(",")[0].trim(); return x || req.socket.remoteAddress || ""; };
const server = http.createServer((req, res) => {
  const path = (req.url || "/").split("?")[0];
  if (path === "/healthz") { res.writeHead(200, { "content-type": "text/plain" }); return res.end("ok"); }
  const open = path.startsWith("/api/hooks/");
  const ip = clientIp(req);
  if (!open) {
    const f = fails.get(ip) || { n: 0, t: 0 };
    if (f.n >= 8 && Date.now() - f.t < 60_000) { res.writeHead(429, { "retry-after": "60" }); return res.end("Too many attempts"); }
    if (!okAuth(req.headers.authorization)) {
      fails.set(ip, { n: (Date.now() - f.t < 60_000 ? f.n : 0) + (req.headers.authorization ? 1 : 0), t: Date.now() });
      res.writeHead(401, { "www-authenticate": 'Basic realm="Lugar private preview", charset="UTF-8"', "content-type": "text/plain" });
      return res.end("Private preview. Sign in with the preview password.");
    }
  }
  const headers = { ...req.headers };
  delete headers["x-real-ip"]; delete headers["x-lugar-edge"]; delete headers["authorization"];
  headers["x-real-ip"] = ip; headers["x-lugar-edge"] = EDGE; headers["x-forwarded-proto"] = "https";
  const up = http.request({ host: "127.0.0.1", port: UP, method: req.method, path: req.url, headers }, (r) => { res.writeHead(r.statusCode || 502, r.headers); r.pipe(res); });
  up.on("error", () => { if (!res.headersSent) res.writeHead(502, { "content-type": "text/plain" }); res.end("App is starting, retry in a few seconds."); });
  req.pipe(up);
});
server.listen(PORT, "0.0.0.0", () => console.log("[gate] listening on " + PORT));

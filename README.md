# lugar-deploy
Hosting glue for the private Lugar test environment (Render). No product code and no secrets here.
Build: clones maaroufb/lugar (private) at LUGAR_REF using the GH_TOKEN build variable, builds, and runs the app behind gate.mjs (password gate, edge headers, /healthz, open /api/hooks/ for payment webhooks).
Test mode payments only.

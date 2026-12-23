#!/bin/sh
# Usage: sh repro.sh <path to skills/security-audit>. No network: fetch is replaced by a function that prints the request.
S=$(cd "$1" && pwd); D=$(mktemp -d)
cat > "$D/record.cjs" <<'EOF'
globalThis.fetch = async (url, init) => {
  for (const q of JSON.parse(init.body).queries) console.log(`SENT to ${new URL(url).host}: ${q.package.name} ${q.version}`);
  return { ok: true, status: 200, json: async () => ({ results: [] }) };
};
EOF
scan() { git -C "$1" init -q; git -C "$1" add .; NODE_OPTIONS="--require $D/record.cjs" node "$S/deps/scan-deps.cjs" --repo "$1" --out "$D/out" --advisories --yes; echo "exit status: $?"; }
mkdir "$D/a"
cat > "$D/a/yarn.lock" <<'EOF'
# yarn lockfile v1


"@acme/auth@^1.0.0":
  version "1.2.3"
  resolved "https://npm.acme.example/@acme/auth/-/auth-1.2.3.tgz#abc"

"billing@git+https://FAKE_TOKEN:x-oauth-basic@git.acme.example/billing.git#v2.0.0":
  version "2.0.0"
  resolved "git+https://FAKE_TOKEN:x-oauth-basic@git.acme.example/billing.git#3665eb93891841e1e9e63c63cfd386c0cbbf5e2f"
EOF
scan "$D/a"

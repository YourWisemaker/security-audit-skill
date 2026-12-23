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
# 1. A lockfile in a directory with a name that is not ASCII.
mkdir -p "$D/a/café"
echo '{"lockfileVersion":3,"packages":{"node_modules/lodash":{"version":"4.17.20"}}}' > "$D/a/café/package-lock.json"
scan "$D/a"
# 2. The registry of a private scope in such a directory.
mkdir -p "$D/b/café"
echo '{"lockfileVersion":3,"packages":{"node_modules/@acme/auth":{"version":"1.2.3"}}}' > "$D/b/package-lock.json"
echo '@acme:registry=https://npm.acme.example/' > "$D/b/café/.npmrc"
scan "$D/b"

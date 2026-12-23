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
cat > "$D/a/pnpm-workspace.yaml" <<'EOF'
packages:
  - .
registries:
  "@acme": https://npm.acme.example/
EOF
cat > "$D/a/pnpm-lock.yaml" <<'EOF'
lockfileVersion: '9.0'

packages:

  '@acme/auth@1.2.3':
    resolution: {integrity: sha512-x}
EOF
scan "$D/a"

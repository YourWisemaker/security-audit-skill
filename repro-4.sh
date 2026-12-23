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
mkdir -p "$D/a/requirements"
echo '-r requirements/base.txt' > "$D/a/requirements.txt"
echo 'django==3.2.0' > "$D/a/requirements/base.txt"
echo 'jinja2==2.10' > "$D/a/dev-requirements.txt"
scan "$D/a"

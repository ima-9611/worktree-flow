#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'not ok: %s\n' "$*" >&2; exit 1; }
ok() { printf 'ok: %s\n' "$*"; }

repo="$TMP/repo"
mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.name tester
git -C "$repo" config user.email tester
printf 'seed\n' > "$repo/seed.txt"
git -C "$repo" add seed.txt
git -C "$repo" commit -q -m seed

config="$TMP/worktrees.toml"
cat > "$config" <<EOF
root = "$TMP/trees"
branch_prefix = "exp/"
delete_branch = true
EOF

cd "$repo"
out=$("$ROOT/bin/wt-new" --config "$config" rpc-cache)
[ "$out" = "$TMP/trees/rpc-cache" ] || fail "unexpected worktree path"
[ -d "$out" ] || fail "worktree directory missing"
git show-ref --verify --quiet refs/heads/exp/rpc-cache || fail "branch missing"
git worktree list --porcelain | grep -Fqx "worktree $out" || fail "worktree not registered"

"$ROOT/bin/wt-rm" --config "$config" rpc-cache >/dev/null
[ ! -d "$out" ] || fail "worktree directory remains"
if git show-ref --verify --quiet refs/heads/exp/rpc-cache; then
  fail "branch remains after removal"
fi

mkdir -p "$TMP/trees/rpc-cache"
if "$ROOT/bin/wt-new" --config "$config" rpc-cache >/dev/null 2>&1; then
  fail "existing path accepted"
fi
rm -rf "$TMP/trees/rpc-cache"

if "$ROOT/bin/wt-new" --config "$config" 'Bad Slug' >/dev/null 2>&1; then
  fail "invalid slug accepted"
fi

ok "worktree lifecycle"
printf 'all tests passed\n'

# shellcheck shell=bash
# Shared helpers for the worktree experiment flow.

wt_die() {
  printf 'wt: %s\n' "$*" >&2
  return 1
}

wt_config_get() {
  local file=$1 key=$2 fallback=$3 line value
  [ -f "$file" ] || { printf '%s\n' "$fallback"; return 0; }
  line=$(grep -E "^[[:space:]]*${key}[[:space:]]*=" "$file" | tail -n 1 || true)
  [ -n "$line" ] || { printf '%s\n' "$fallback"; return 0; }
  value=${line#*=}
  value=${value%%#*}
  value=$(printf '%s' "$value" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/^"//; s/"$//')
  [ -n "$value" ] && printf '%s\n' "$value" || printf '%s\n' "$fallback"
}

wt_repo_root() {
  git rev-parse --show-toplevel 2>/dev/null
}

wt_valid_slug() {
  case $1 in
    ''|*[!a-z0-9-]*|[!a-z0-9]*) return 1 ;;
  esac
  case $1 in
    *-) return 1 ;;
  esac
  return 0
}

wt_root_dir() {
  local repo=$1 config=$2 root
  root=$(wt_config_get "$config" root "../worktrees")
  case $root in
    /*) printf '%s\n' "$root" ;;
    *) printf '%s\n' "$repo/$root" ;;
  esac
}

wt_branch_for() {
  local config=$1 slug=$2 prefix
  prefix=$(wt_config_get "$config" branch_prefix "exp/")
  printf '%s%s\n' "$prefix" "$slug"
}

wt_worktree_path() {
  local root=$1 slug=$2
  printf '%s/%s\n' "$root" "$slug"
}

wt_has_worktree() {
  local repo=$1 path=$2
  git -C "$repo" worktree list --porcelain | grep -Fqx "worktree $path"
}

wt_branch_exists() {
  local repo=$1 branch=$2
  git -C "$repo" show-ref --verify --quiet "refs/heads/$branch"
}

wt_create() {
  local repo=$1 config=$2 slug=$3 base=$4 root path branch
  wt_valid_slug "$slug" || wt_die "invalid experiment slug: $slug"
  root=$(wt_root_dir "$repo" "$config")
  path=$(wt_worktree_path "$root" "$slug")
  branch=$(wt_branch_for "$config" "$slug")
  mkdir -p "$root"
  if wt_has_worktree "$repo" "$path"; then
    wt_die "worktree already registered: $path"
    return 1
  fi
  if [ -e "$path" ]; then
    wt_die "path already exists: $path"
    return 1
  fi
  if wt_branch_exists "$repo" "$branch"; then
    git -C "$repo" worktree add "$path" "$branch"
  else
    git -C "$repo" worktree add -b "$branch" "$path" "$base"
  fi
  printf '%s\n' "$path"
}

wt_remove() {
  local repo=$1 config=$2 slug=$3 force=$4 root path branch delete_branch
  wt_valid_slug "$slug" || wt_die "invalid experiment slug: $slug"
  root=$(wt_root_dir "$repo" "$config")
  path=$(wt_worktree_path "$root" "$slug")
  branch=$(wt_branch_for "$config" "$slug")
  delete_branch=$(wt_config_get "$config" delete_branch "false")
  if ! wt_has_worktree "$repo" "$path"; then
    wt_die "worktree not registered: $path"
    return 1
  fi
  if [ "$force" = "yes" ]; then
    git -C "$repo" worktree remove --force "$path"
  else
    git -C "$repo" worktree remove "$path"
  fi
  if [ "$delete_branch" = "true" ] && wt_branch_exists "$repo" "$branch"; then
    git -C "$repo" branch -d "$branch" >/dev/null
  fi
  printf 'removed %s\n' "$path"
}

wt_list() {
  local repo=$1
  git -C "$repo" worktree list
}

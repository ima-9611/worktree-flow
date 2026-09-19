# Worktree flow notes

The helper set follows a narrow assumption: one experiment maps to one branch and one worktree path. The path is derived from the experiment slug, while the branch name is derived from the configured prefix and the same slug. This keeps listing and cleanup deterministic.

## Configuration

`config/worktrees.toml` currently exposes four values:

- `root`: base directory for worktrees. Relative values resolve against the repository root.
- `branch_prefix`: prefix applied to every experiment branch.
- `base_ref`: commit or ref used when a branch is created for the first time.
- `delete_branch`: when true, `wt-rm` deletes the experiment branch after removing the worktree.

The parser reads flat `key = value` entries and ignores sections. Quoted strings and unquoted scalars are both accepted. Comments after a value are stripped.

## Safety checks

`wt-new` rejects invalid slugs, existing paths, and already registered worktrees. `wt-rm` refuses to remove a dirty worktree unless `--force` is supplied. Branch deletion is opt-in and only runs after the worktree removal succeeds.

## Limits

The scripts do not create remotes, fetch refs, or install hooks. Those operations stay outside the experiment flow so the commands remain auditable.

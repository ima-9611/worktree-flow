# worktree-flow

Helpers for creating and removing one git worktree per experiment. The scripts read defaults from `config/worktrees.toml`, validate experiment slugs, and keep branch names under a configurable prefix.

```sh
bin/wt-new rpc-cache && bin/wt-rm rpc-cache
```

`bin/wt-new` prints the created path; `bin/wt-rm` refuses to delete dirty worktrees unless `--force` is passed.

See `docs/notes.md` for layout assumptions.

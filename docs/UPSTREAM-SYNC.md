# Upstream sync policy (nekomo ← MetaCubeX/mihomo)

- `upstream` remote: `https://github.com/MetaCubeX/mihomo.git`
- `origin` remote: `https://github.com/Hope2333/nekomo.git`
- Baseline: upstream tag `v1.19.36`, commit `d3dadabf36a8bc9b957f3b023e2b41d47cc17cd0`,
  pinned by the annotated tag `baseline-1.19.36` (points at the upstream commit).
- Full upstream history is retained; nekomo commits sit on top of the baseline commit.

## Sync procedure

1. Fetch the new upstream tag and record it:
   ```sh
   git fetch upstream --tags
   git rev-parse upstream/<new-tag>^{commit}
   ```
2. Rebase nekomo's own commits (the trim commits and docs/build commits) onto the new
   upstream commit:
   ```sh
   git checkout main
   git rebase --onto <new-upstream-commit> baseline-1.19.36 main
   ```
   (i.e. rebase the nekomo commits on top of the new upstream commit, not a merge of
   upstream `main`.)
3. Trim commits are kept as separate commits, one per trimmed feature, so conflicts are
   localized and a single trim can be reverted independently. **Do not squash trim commits.**
4. Tag the new baseline (`git tag -a baseline-<version> -m ... <upstream-commit>`), update
   this file and `docs/REPRODUCIBLE.md`, rebuild and verify the config-compat checks before
   pushing.

## Rules

- Never force-push over the baseline tag; baseline tags are immutable records of the
  upstream commit.
- Do not merge upstream `main` directly; always rebase onto an upstream release tag.
- After syncing, re-run the trim compatibility checks (`docs/TRIM.md`) and rebuild the
  reproducibility hashes (`docs/REPRODUCIBLE.md`).

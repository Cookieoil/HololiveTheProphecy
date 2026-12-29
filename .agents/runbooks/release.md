# Runbook — client release and asset budgets

`.github/workflows/validate_game_data.yml` proves a change is correct; `.github/workflows/release_client.yml`
turns a green commit into the file a player downloads. Local entry point for the static half is
`python Tools/check_asset_budgets.py`; the runtime half is the budget check inside
`Tools/SnapshotRunner.gd` (its peaks land in `reports/ui-snapshots/manifest.json` and on the PR summary).

## Cutting a release

1. Bump `config/version` in `project.godot` (`"0.1.0"` -> `"0.2.0"`).
2. Land the bump on `main` and wait for `Validate Game Data` to pass on that commit, then tag and
   push: `git tag v0.2.0 && git push origin v0.2.0`. The `version` job refuses a tag whose commit
   has no successful `Validate Game Data` push run.
3. `Release Client` exports Windows, Linux and Web from `Tools/export_presets.ci.cfg` (copied over
   the gitignored `export_presets.cfg`), runs `Tools/sanitize_export.py --scrub` then `--audit` on
   each build, zips them with `SHA256SUMS.txt`, and creates the GitHub Release.
   The tag must equal `v<config/version>` or the `version` job fails before anything exports.

## Rehearsing without publishing

`gh workflow run release_client.yml -f release_mode=dry_run` builds all three targets and uploads
them as the `release-client` artifact; nothing is published. `-f release_mode=prerelease` creates a
GitHub prerelease for `v<config/version>`; `-f release_mode=release` publishes a full release.

## Optional itch.io delivery

Set the `BUTLER_API_KEY` secret and the `ITCH_TARGET` variable (`user/game`) on the repository. A
`release_mode=release` run then pushes the same archives to the `windows`, `linux` and `web`
channels with `butler`; any other mode, or either value unset, prints a notice and ships the GitHub
release only.

## Budgets

- **Static (`Tools/check_asset_budgets.py`)**: per-file size, texture edge (`MAX_TEXTURE_EDGE`,
  allowlist `TEXTURE_EDGE_ALLOWLIST`), banned authoring sources and total shipped payload over
  `Core/`, `Managers/`, `Scenes/`, `Skills/`, `Shaders/` and `Data/` (`Data/xlsx/` excluded).
- **Runtime (`Tools/SnapshotRunner.gd`)**: deterministic `Performance` monitors sampled on every
  shot — orphan nodes (`0`), node count, draw calls, static memory and video memory. Frame time is
  reported, never gated: software GL on a CI runner is noisy.

Fix the asset, not the budget. A raised ceiling or an allowlist entry is a deliberate decision in
the diff, never a silent bypass.

## Not automated yet

Signing and notarisation (Windows Authenticode, macOS). Add the signing step between `--audit` and
`Package builds` once certificates exist as CI secrets; `application/modify_resources=false` in
`Tools/export_presets.ci.cfg` is what keeps the current Windows export working on a Linux runner.

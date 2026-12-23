# Step 05 — Competency Artifact (`output/SKILL.md`)

## Objective
Document the Figma-to-UI8Kit workflow you just performed as a reusable skill, backed by a **real commit SHA** from this repository.

## Tasks
1. Find the commit that added your tokens (or your validator, or the screen):
   ```sh
   git log --diff-filter=A --format=%h --abbrev=7 -- design/tokens.json
   ```
2. Create `output/SKILL.md` with exactly this heading structure:
   - `# UI8Kit Atomic Design & Figma Competency`
   - `## Verified Workflow` — the audit, tokens, decomposition and composition you did
   - `## Token Mapping` — mention at least a colour role (for example `primary`), the `space-N` tokens and the `8+4` grid
   - `## Layer Dependency Rules` — name atoms, components, organisms, blocks and screens and show the direction with `->`
   - `## Kit and Library` — explain how `ui8kit/design` compiles `skins/*.json` and the atomic specs into `<app>.fig` plus `<app>.manifest.json`, that `kit.fig` is published as a library and app files (`marketing.fig`, `dashboard.fig`, `cabinet.fig`) relink to it with **Swap library** because component names are identical across files, and that the Theme modes `Light` and `Dark` switch the semantic colours
   - `## Key Commands` — include `sh starter/verify-design.sh`
   - `## CI Integration` — the CI step you wired
   - `## Completion Evidence` — the real 7+ character SHA of the commit that added `design/tokens.json`, `starter/verify-design.sh` or `screens/ProductScreen.svelte`
3. Commit:
   ```sh
   git add output/SKILL.md
   git commit -m "docs(skill): record UI8Kit atomic design competency"
   ```

## Acceptance Criteria
- `output/SKILL.md` is committed and contains all eight headings with the required content.
- The evidence SHA exists in this repository's history.
- `sh verify/run.sh` prints `5/5 PASSED — COURSE COMPLETED` and exits `0`.

## Verify
```sh
sh verify/run.sh
```

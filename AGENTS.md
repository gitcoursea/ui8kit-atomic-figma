# AGENTS.md — UI8Kit → Atomic Design & Figma

This repository is an executable competency course. Follow this contract to complete it cleanly and produce a verified `output/SKILL.md` artifact.

## Mission
Complete Steps 01 through 05 in order — audit a Figma spec, extract tokens, build Atomic Design layers in Svelte 5, add a design-contract validator to CI — until `sh verify/run.sh` passes `5/5` with exit code `0`.

## Rules (Strict)
1. **Do not modify `verify/run.sh` or `starter/figma-spec.json`** and never falsify checks. Everything must pass through genuine files, code and Git history.
2. **Work step-by-step:** read `steps/01-figma-audit-and-tokens.md` through `steps/05-competency-skill.md` in order and `git commit` after each step (the verifier reads committed files).
3. **UI8Kit contract:**
   - Colours only through semantic tokens (`bg-primary`, `text-muted-foreground`...) — never hex, `rgb()/hsl()/oklch()`, palette classes, `bg-white`/`text-black` or inline `style`. Semantic tokens switch with the Light and Dark Theme modes, so the components work in both.
   - Step 01 also commits `design/skin.json` (ui8kit/design skin format, Light and Dark) and a `## Layer mapping` section in `design/audit.md`.
   - Spacing on the 8+4 grid: even Tailwind steps; odd (4 px) steps only inside `atoms/Button.svelte` and `atoms/Badge.svelte`; no half steps, no arbitrary `[...]` values. Controls are 32/40/48 px high.
   - Above the atoms layer use no raw HTML tags: compose atoms (`Block tag=...` for landmarks, `Title as={n}` for headings).
   - Dependency direction: screens → blocks → organisms → components → atoms. Imports go only downward.
   - Interface text lives in `content/` and is passed as props. English only in code.
4. **Stay POSIX-compliant:** `starter/verify-design.sh` must use `#!/bin/sh` and only grep/sed/awk/find — no Node, Python or bash-only features.

## Local Verification
Run at any time:
```sh
sh verify/run.sh
```
- Exit `1`: prints `[PASS]` / `[FAIL]` per step and points to the next step file.
- Exit `0`: prints `5/5 PASSED — COURSE COMPLETED`.

## Machine-Readable Manifest
See [`course.json`](course.json) for structured metadata, step list and expected artifacts.

## Deliverable
Commit all changes and push to your repository so CI runs green on your Git platform.

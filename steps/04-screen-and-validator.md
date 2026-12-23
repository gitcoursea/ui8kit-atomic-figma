# Step 04 — Full Screen, Design Contract Validator & CI

## Objective
Assemble `screens/ProductScreen.svelte` and write an executable **design contract validator** (`starter/verify-design.sh`) that guards the whole design in CI. The verifier does not trust your script: it runs it against the clean design (must pass) and against **broken copies** of it (must fail).

## Tasks
1. Create `screens/ProductScreen.svelte`. Svelte allows several root nodes, so render the page as siblings:
   - `Header` (organism, the `header` landmark)
   - `Block tag="main" id="main-content" aria-label=...` containing `HeroBlock`, `FeaturesBlock`, `PricingBlock`
   - `Footer` (organism, the `footer` landmark)

   Accessibility: exactly **one** `main`, one `h1`, heading levels without gaps (**h1 -> h2 -> h3**), and an `aria-label` on every landmark.
2. Write `starter/verify-design.sh`: starts with `#!/bin/sh`, pure POSIX (grep, sed, awk, find; no Node), executable, usage `sh starter/verify-design.sh [root-dir]` (default `.`). It prints a `FAIL:` line per violation and exits **0** when the design is clean, **1** otherwise. It must detect:
   - **Dependency direction:** an upward import (a component importing a block, an atom importing a component...). Imports may use single or double quotes.
   - **8+4 spacing:** an odd 4 px step outside Button and Badge (`p-3`), a half step (`gap-2.5`), an arbitrary value (`w-[13px]`).
   - **Landmarks and a11y:** landmark files without `aria-label`/`aria-labelledby`, a missing `footer` (or `header`, `main`, `section`) landmark, a skipped heading level, a second `h1`.
3. Make it executable and run it:
   ```sh
   chmod +x starter/verify-design.sh
   sh starter/verify-design.sh
   ```
4. Wire it into an active CI file (for example add a step to `.github/workflows/verify.yml` or `.gitverse/workflows/verify.yaml`, `.sourcecraft/ci.yaml`, `.gitlab-ci.yml`, `.gitea/workflows/verify.yml`):
   ```yaml
         - name: Verify design contract
           run: sh starter/verify-design.sh
   ```
5. Commit:
   ```sh
   git add screens starter/verify-design.sh .github/workflows/verify.yml
   git commit -m "feat(screen): assemble ProductScreen with design validator"
   ```

## Acceptance Criteria
- `screens/ProductScreen.svelte` imports Header, Footer, HeroBlock, FeaturesBlock and PricingBlock, uses no raw tags, renders the single `main` landmark and satisfies the heading and label rules.
- `starter/verify-design.sh` is executable, starts with `#!/bin/sh`, exits 0 on the clean design and non-zero on each of nine broken copies (upward imports, odd step, half step, arbitrary value, lost labels, missing footer landmark, skipped heading level, second h1).
- An active CI workflow runs `starter/verify-design.sh`.

## Verify
```sh
sh verify/run.sh
```

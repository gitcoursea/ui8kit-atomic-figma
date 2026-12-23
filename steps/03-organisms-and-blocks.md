# Step 03 — Organisms & Blocks Assembly

## Objective
Compose bigger pieces **strictly from lower layers**: two organisms and three blocks, without copying any raw markup.

## Dependency direction
```text
screens -> blocks -> organisms -> components -> atoms
```
A layer imports only from layers **below** it. Never sideways (same layer) and never upward.

## Tasks
1. Create organisms in `organisms/`:
   - `Header.svelte` — root `Block tag="header"`, composes `NavItem` (component) and `Button` (atom)
   - `Footer.svelte` — root `Block tag="footer"`, composes atoms (and NavItem if you like)
2. Create blocks in `blocks/`:
   - `HeroBlock.svelte` — `Block tag="section"` with `Badge`, `Title as={1}`, `Text` and two `Button`s
   - `FeaturesBlock.svelte` — section with `Title as={2}` and three `StatCard`s
   - `PricingBlock.svelte` — section with `Title as={2}` and three `PricingCard`s
3. Interface text lives in content, not in markup (UI8Kit contract rule 04): put it in `content/product.ts` and pass it down as props. English only.
4. Make the grids responsive with `md:` / `lg:` classes (for example `grid-cols-1 md:grid-cols-3`).
5. Every landmark (`header`, `footer`, `section`) carries an `aria-label` (or `aria-labelledby`).
6. Commit:
   ```sh
   git add content organisms blocks
   git commit -m "feat(ui): compose organisms and blocks"
   ```

## Acceptance Criteria
- The five files exist and are committed; Header imports `NavItem` and `Button`; HeroBlock imports `Button`, `Badge`, `Title`, `Text`; FeaturesBlock imports `StatCard`; PricingBlock imports `PricingCard`.
- Organisms import only atoms and components; blocks import only atoms, components and organisms.
- No raw native tags (`div`, `h2`, `button`...) and no forbidden colour or spacing values; blocks contain responsive classes.

## Verify
```sh
sh verify/run.sh
```

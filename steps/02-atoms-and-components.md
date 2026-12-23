# Step 02 — Atoms & Components Decomposition

## Objective
Turn the audit into code: seven **atoms** and three **components** as Svelte 5 files with typed prop contracts, styled only with semantic tokens on the 8+4 grid.

## Tasks
1. Create the atoms in `atoms/` (each declares its props with Svelte 5 `$props()`):

   | File | Prop contract |
   | --- | --- |
   | `Box.svelte` | plain `div`, `class`, children |
   | `Block.svelte` | `tag` (`div`, `section`, `header`, `main`, `footer`, `nav`, `aside`, `article`...) for landmarks |
   | `Text.svelte` | `tag` (`p`, `span`...), `size`, `tone` |
   | `Title.svelte` | `as` (1 to 6, renders `h1` to `h6`) |
   | `Button.svelte` | `variant`, `size`; heights `h-8` (32), `h-10` (40), `h-12` (48) — never 36 |
   | `Badge.svelte` | `variant` |
   | `Link.svelte` | anchor with `class`, `href` |

2. Create the components in `components/` by composing atoms (import from `../atoms/`, no raw HTML tags):
   - `StatCard.svelte` — uses at least `Badge` (plus Text and Title)
   - `NavItem.svelte` — a navigation entry
   - `PricingCard.svelte` — uses at least `Button`

   Fix the off-grid findings from Step 01 while you build: Button default is 40 px, NavItem gap is 8 px, PricingCard padding is 24 px.
3. Style rules (UI8Kit contract rule 03):
   - Colours only through semantic tokens: `bg-primary`, `bg-card`, `text-muted-foreground`, `border-border`, `ring-ring`... Each component uses at least one. **No** hex, `rgb()/hsl()/oklch()`, palette classes (`bg-blue-500`), `bg-white`/`text-black`, or inline `style`.
   - Spacing: even Tailwind steps (`p-6`, `gap-2`, `py-4`). Odd 4 px steps (`px-3`, `py-1`) only inside `Button.svelte` and `Badge.svelte`. No half steps (`gap-2.5`) and **no arbitrary values** (`w-[13px]`).
4. Commit:
   ```sh
   git add atoms components
   git commit -m "feat(ui): add atoms and components"
   ```

## Acceptance Criteria
- All ten files exist and are committed; every atom and component uses `$props()`.
- Atoms import no other layer; components import only from `../atoms/` (and `../content/`).
- No raw native tags in components; zero forbidden colour, style or spacing values in atoms and components.

## Verify
```sh
sh verify/run.sh
```

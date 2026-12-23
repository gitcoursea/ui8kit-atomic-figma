# Step 01 — Figma Layout Audit & Design Tokens Extraction

## Objective
Read a structured export of a `ui8kit/design` kit file (`starter/figma-spec.json`: the skin, the kit pages, the dual-mode Figma Variables and a SaaS product screen) and turn it into three committed artifacts: a layer audit with a layer mapping, a design-token file with **Light** and **Dark** modes, and a `ui8kit/design` skin, all on the **8+4 grid**.

## Background

### How ui8kit/design builds Figma files
[`ui8kit/design`](https://github.com/ui8kit/design) turns code into Figma files; nothing in a `.fig` is drawn by hand:

```text
skins/*.json  +  packages/* (atomic levels)  +  apps/<app>/app.ts (screens)
        │
        ▼
spec JSON  ──▶  engine (ui8kit/figma)  ──▶  figma/<app>.fig  +  figma/<app>.manifest.json  +  figma/previews/<app>/
```

- A **skin** (`skins/default.json`, `skins/sky.json`, validated by `skins/skin.schema.json`) holds `id`, `name`, a base `radius`, `fonts` (sans, mono), `fontStyles`, the `light` and `dark` colour tokens and `shadows` for both modes.
- Every built file (`kit.fig`, `marketing.fig`, `dashboard.fig`, `commerce.fig`, `cabinet.fig`) has the same **kit pages**: Cover, Read Me, Changelog, Foundations, Primitives, Components, Patterns, Templates, Screens, Themes.
- **Variables** live in three collections: **Skin** (one mode per skin; raw values `color/<token>/light`, `color/<token>/dark`, `size/radius-*`, `font/*`), **Theme** (modes **Light** and **Dark**; the semantic tokens every layer binds, aliasing the Skin collection) and **Spacing** (one mode `8+4`; `space/N` is N × 4 px). A frame picks its skin with the Skin mode and light or dark with the Theme mode. Text styles are named `text-<size>/<weight>`; effect styles are `shadow-xs/sm/md/lg`, `ring/focus` and `ring/invalid`.
- `figma/<app>.manifest.json` records `app`, `kitVersion`, `sources`, `skins`, the components with their levels, the screens, the engine and the SHA-256 of the `.fig` and of the spec, so a stale file is detected.
- **One library:** every app file carries its own copy of the kit pages built from the same packages, so component sets, variant names and property names are identical in `kit.fig` and in every app file, and variables match by collection and variable name. The intended workflow is to publish `kit.fig` as a library and use **Swap library** in an app file (`marketing.fig`, `dashboard.fig`, `cabinet.fig`) to replace the local components with the published kit, matching by name (`ui8kit/design` marks this workflow as not verified end to end yet).

`starter/figma-spec.json` mirrors this model: `schema`, `generator`, `skin`, `kitPages`, `variables` (Skin, Theme, Spacing), `styles` (text, effect, radii, spacing), `library` and `nodes`.

### Layer mapping: Figma kit ↔ Svelte code

| Rank | ui8kit/design kit layer (Figma page) | ui8kit/design role | Svelte code layer (this course) | Made of |
| --- | --- | --- | --- | --- |
| 0 | **Foundations** | variables and styles | `design/tokens.json` and `design/skin.json` | skin values |
| 1 | **Primitives** | atoms | `atoms/` | foundations only |
| 2 | **Components** | molecules | `components/` | atoms |
| 3 | **Patterns** | organisms | `organisms/` | components and atoms |
| 4 | **Templates** | page skeletons | `blocks/` | organisms, components, atoms |
| 5 | **Screens** | screens | `screens/` | instances of any layer below |

The other kit pages (Cover, Read Me, Changelog, Themes) are documentation and theme previews, not code layers. The Themes page shows the same screen in every skin and mode; only the variable modes of the frame differ.

Rules of thumb: a node with **no instances** is an atom (Primitives); a node built only from atoms is a component; shared page chrome (header, footer) is an organism (Patterns); a full-width page section (`role: "section"`) is a block (Templates); the root screen frame is a screen. Code-only layout primitives (`Box`, `Block`, `Link`) have no Figma master and are atoms too.

The 8+4 grid (from [ui8kit/contract](https://github.com/ui8kit/contract) rule 03): every layout size and gap is a multiple of **8 px**; **4 px** steps are allowed only inside controls and small elements (Button, Badge, Input...); Button, Input and Select are **32, 40 or 48 px** high; line heights sit on 8 px.

## Tasks
1. Read `starter/figma-spec.json`: `kitPages`, `skin`, `variables` (Skin values for light and dark), `styles`, then `nodes`.
2. Create `design/audit.md` with these `##` sections:
   - `## Layer mapping` — a table that maps each ui8kit/design kit layer to its Svelte code layer, one line per pair: Foundations → `design/tokens.json` and `design/skin.json`, Primitives → `atoms/`, Components → `components/`, Patterns → `organisms/`, Templates → `blocks/`, Screens → `screens/`. Also list the kit pages: Cover, Read Me, Changelog, Foundations, Primitives, Components, Patterns, Templates, Screens, Themes.
   - `## Atoms` — Button, Badge, Text, Title
   - `## Components` — StatCard, NavItem, PricingCard
   - `## Organisms` — Header, Footer
   - `## Blocks` — HeroBlock, FeaturesBlock, PricingBlock
   - `## Screens` — ProductScreen
   - `## Off-grid findings` — every node that breaks the 8+4 grid (find them: one control height, one gap, one padding), each with its Figma id and the on-grid value it must move to

   Under each layer section list every node of that layer as `Name` (Figma id), for example `Button` (20:1).
3. Create `design/tokens.json` with both Theme modes (values come from the Skin variables `color/<role>/light` and `color/<role>/dark`, not from memory):
   ```json
   {
     "schema": "urn:gitcourse:design-tokens:2",
     "grid": "8+4",
     "skin": "pulse",
     "color": {
       "light": { "background": "#ffffff" },
       "dark": { "background": "#0b1220" }
     },
     "typography": { "text-xs": { "fontSize": 12, "lineHeight": 16 } },
     "radius": { "sm": 6 },
     "spacing": { "space-1": 4 }
   }
   ```
   - **color.light** and **color.dark** (13 roles each, hex): `background`, `foreground`, `card`, `primary`, `primary-foreground`, `secondary`, `muted`, `muted-foreground`, `accent`, `accent-foreground`, `destructive`, `border`, `ring`. `light.background` and `dark.background` must differ.
   - **typography** (8 steps): `text-xs` ← text-xs/medium, `text-sm` ← text-sm/normal, `text-base` ← text-base/normal, `text-lg` ← text-lg/normal, `text-xl` ← text-xl/semibold, `text-2xl` ← text-2xl/semibold, `text-3xl` ← text-3xl/bold, `text-4xl` ← text-4xl/bold (copy `fontSize` and `lineHeight`).
   - **radius**: `sm` ← radius-sm, `md` ← radius-md, `lg` ← radius-lg, `xl` ← radius-xl (the skin base radius × 0.6, × 0.8, × 1, × 1.4).
   - **spacing**: the 8+4 scale `space-N = N × 4 px` for N = 1, 2, 3, 4, 6, 8, 12, 16, 24. Odd N (4 px steps) are for controls only.
4. Create `design/skin.json` in the `ui8kit/design` skin format (`skins/*.json`):
   ```json
   {
     "id": "pulse",
     "name": "Pulse",
     "radius": 10,
     "fonts": { "sans": "Inter", "mono": "JetBrains Mono" },
     "fontStyles": { "normal": "Regular", "medium": "Medium", "semibold": "SemiBold", "bold": "Bold" },
     "light": { "background": "#ffffff", "card-foreground": "#0f172a" },
     "dark": { "background": "#0b1220", "card-foreground": "#f1f5f9" },
     "shadows": { "light": { "xs": "...", "sm": "...", "md": "...", "lg": "..." }, "dark": { "xs": "...", "sm": "...", "md": "...", "lg": "..." } }
   }
   ```
   `light` and `dark` carry all 19 skin roles: the 13 roles of `tokens.json` plus `card-foreground`, `popover`, `popover-foreground`, `secondary-foreground`, `destructive-foreground` and `input`. Copy every value from the Skin variables. The 13 shared roles must equal `design/tokens.json`.
5. Commit the three files with a Conventional Commit:
   ```sh
   git add design/audit.md design/tokens.json design/skin.json
   git commit -m "feat(design): audit the ui8kit/design kit, extract Light and Dark tokens and the skin"
   ```

## Acceptance Criteria
- `design/audit.md` has `## Layer mapping` with all six kit layers and their code targets on the same line, lists the kit pages, lists each node under the right layer with its Figma id, and the three off-grid nodes under `## Off-grid findings`.
- `design/tokens.json` has `"grid": "8+4"`, `"skin": "pulse"` and the groups `color` (with `light` and `dark`), `typography`, `radius`, `spacing`; every colour of both modes equals the Skin variable; every size and radius equals the Figma value; every `space-N` equals N × 4; every line height is a multiple of 8.
- `design/skin.json` follows the skin format (`id`, `name`, `radius`, `fonts`, `fontStyles`, `light`, `dark`, `shadows`) and matches the Skin variables in both modes.
- All three files are committed, and a Conventional Commit (`feat|docs|chore|refactor|style|build(scope): ...`) touches them.

## Verify
```sh
sh verify/run.sh
```

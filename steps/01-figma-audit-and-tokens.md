# Step 01 — Figma Layout Audit & Design Tokens Extraction

## Objective
Read a structured Figma export (`starter/figma-spec.json`, a SaaS product screen built to [ui8kit/design](https://github.com/ui8kit/design) conventions) and turn it into two committed artifacts: a layer audit and a design-token file on the **8+4 grid**.

## Background
UI8Kit builds every screen bottom-up. This course uses five layers and the rank of a layer is the only thing it may depend on:

| Rank | Layer (this course) | ui8kit/design name | Made of |
| --- | --- | --- | --- |
| 1 | **Atoms** | primitives | foundations (tokens) only |
| 2 | **Components** | components (molecules) | atoms |
| 3 | **Organisms** | patterns | components and atoms |
| 4 | **Blocks** | templates / page sections | organisms, components, atoms |
| 5 | **Screens** | screens | instances of any layer below |

Rules of thumb: a node with **no instances** is an atom; a node built only from atoms is a component; shared page chrome (header, footer) is an organism; a full-width page section (`role: "section"`) is a block; the root screen frame is a screen. Code-only layout primitives (`Box`, `Block`, `Link`) have no Figma master and are atoms too.

The 8+4 grid (from [ui8kit/contract](https://github.com/ui8kit/contract) rule 03): every layout size and gap is a multiple of **8 px**; **4 px** steps are allowed only inside controls and small elements (Button, Badge, Input...); Button, Input and Select are **32, 40 or 48 px** high; line heights sit on 8 px.

## Tasks
1. Read `starter/figma-spec.json` (styles, then `nodes`).
2. Create `design/audit.md` with exactly these `##` sections. Under each layer section list every node of that layer as `Name` (Figma id), for example `Button` (20:1):
   - `## Atoms` — Button, Badge, Text, Title
   - `## Components` — StatCard, NavItem, PricingCard
   - `## Organisms` — Header, Footer
   - `## Blocks` — HeroBlock, FeaturesBlock, PricingBlock
   - `## Screens` — ProductScreen
   - `## Off-grid findings` — every node that breaks the 8+4 grid (find them: one control height, one gap, one padding), each with its Figma id and the on-grid value it must move to
3. Create `design/tokens.json` in this shape (values come from the spec, not from memory):
   ```json
   {
     "schema": "urn:gitcourse:design-tokens:1",
     "grid": "8+4",
     "color": { "background": "#ffffff" },
     "typography": { "text-xs": { "fontSize": 12, "lineHeight": 16 } },
     "radius": { "sm": 6 },
     "spacing": { "space-1": 4 }
   }
   ```
   - **color** (13 roles, hex): `background` ← Neutral/Background, `foreground` ← Neutral/Foreground, `card` ← Neutral/Card, `primary` ← Brand/Primary, `primary-foreground` ← Brand/OnPrimary, `secondary` ← Neutral/Secondary, `muted` ← Neutral/Muted, `muted-foreground` ← Neutral/MutedText, `accent` ← Accent/Surface, `accent-foreground` ← Accent/Text, `destructive` ← Feedback/Danger, `border` ← Neutral/Border, `ring` ← Focus/Ring.
   - **typography** (8 steps): `text-xs` ← Type/Caption, `text-sm` ← Type/Small, `text-base` ← Type/Body, `text-lg` ← Type/Lead, `text-xl` ← Type/H4, `text-2xl` ← Type/H3, `text-3xl` ← Type/H2, `text-4xl` ← Type/H1 (copy `fontSize` and `lineHeight`).
   - **radius**: `sm` ← Radius/Small, `md` ← Radius/Medium, `lg` ← Radius/Large, `xl` ← Radius/XLarge.
   - **spacing**: the 8+4 scale `space-N = N × 4 px` for N = 1, 2, 3, 4, 6, 8, 12, 16, 24. Odd N (4 px steps) are for controls only.
4. Commit both files with a Conventional Commit:
   ```sh
   git add design/audit.md design/tokens.json
   git commit -m "feat(design): audit Figma frames and extract design tokens"
   ```

## Acceptance Criteria
- `design/audit.md` lists each node under the right layer with its Figma id, and the three off-grid nodes under `## Off-grid findings`.
- `design/tokens.json` has the groups `color`, `typography`, `radius`, `spacing` and `"grid": "8+4"`; every colour, size and radius equals the Figma value; every `space-N` equals N × 4; every line height is a multiple of 8.
- Both files are committed, and a Conventional Commit (`feat|docs|chore|refactor|style|build(scope): ...`) touches them.

## Verify
```sh
sh verify/run.sh
```

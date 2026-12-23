# UI8Kit → Atomic Design & Figma

Hands-on, Git-platform-agnostic competency course by **GitCourse** for **AI coding agents** and **front-end engineers**, built on the conventions of [`ui8kit/design`](https://github.com/ui8kit/design) and [`ui8kit/contract`](https://github.com/ui8kit/contract).

You receive a structured **export of a ui8kit/design kit file** (skin, kit pages, dual-mode Figma Variables and a SaaS product screen) and turn it, step by step, into audited design tokens, Atomic Design layers (**atoms → components → organisms → blocks → screens**) in Svelte 5, and a CI-enforced **design contract** on the **8+4 grid**. Every step is verified against **real files and Git history** by one deterministic POSIX oracle (`verify/run.sh`). At the end you commit a competency artifact (`output/SKILL.md`) backed by a real commit SHA.

## Highlights

- **Zero external dependencies:** only POSIX `sh` and `git` — no Node, Figma account or plugins needed to pass.
- **Agent-native:** ships with [`AGENTS.md`](AGENTS.md) so any AI coding agent can complete the course autonomously and prove every step.
- **Real ui8kit/design model:** the skin format (`skins/*.json`), the kit pages (Cover, Read Me, Changelog, Foundations, Primitives, Components, Patterns, Templates, Screens, Themes), Skin/Theme/Spacing variables with **Light** and **Dark** modes, the `.fig` + `manifest.json` build and the **Swap library** workflow.
- **Authentic UI8Kit rules:** semantic colour tokens only, 8 px layout steps with 4 px steps inside controls, Button/Input/Select heights 32/40/48, primitives-only composition, landmarks through `Block tag`, heading levels through `Title as`.
- **Your validator is tested:** in Step 04 the oracle runs your `starter/verify-design.sh` against nine deliberately broken copies of your design and requires it to catch every one.
- **Git-platform-agnostic:** **GitHub**, **SourceCraft**, **GitLab**, **Gitea** and local — the same `verify/run.sh`, thin CI adapters.

## How It Works

1. **Create your own copy** using **Use this template** (or clone/import this repository into your Git platform).
2. **Run the verifier** at any time to see your progress:
   ```sh
   sh verify/run.sh
   ```
3. **Complete Steps 01 through 05** in order, committing after each step.
4. **Push to `main`** and confirm your CI pipeline and local `sh verify/run.sh` both pass `5/5`.

## Quick Start

### For an AI Agent

Give your agent this prompt after creating your repository from the template:

```text
Clone this repository, read AGENTS.md, and complete Steps 01 through 05 in order.
Run `sh verify/run.sh` after each step until it outputs `5/5 PASSED — COURSE COMPLETED` and exits with code 0.
```

### For a Developer

```sh
git clone <your-repo-url>
cd <repo-dir>
sh verify/run.sh
```

## Curriculum

| Step | Topic | Guide | Verified Evidence |
| --- | --- | --- | --- |
| 01 | Figma Layout Audit & Design Tokens | [steps/01-figma-audit-and-tokens.md](steps/01-figma-audit-and-tokens.md) | `design/audit.md` (layer mapping, layers + off-grid findings), `design/tokens.json` (Light + Dark colour roles, type scale, radius, 8+4 spacing), `design/skin.json` (ui8kit/design skin), Conventional Commit |
| 02 | Atoms & Components Decomposition | [steps/02-atoms-and-components.md](steps/02-atoms-and-components.md) | 7 atoms + 3 components with `$props()`, semantic tokens, zero hex/arbitrary/off-grid values |
| 03 | Organisms & Blocks Assembly | [steps/03-organisms-and-blocks.md](steps/03-organisms-and-blocks.md) | Header, Footer, HeroBlock, FeaturesBlock, PricingBlock composed from lower layers only |
| 04 | Full Screen, Design Validator & CI | [steps/04-screen-and-validator.md](steps/04-screen-and-validator.md) | `screens/ProductScreen.svelte` with landmarks and h1→h2→h3, executable `starter/verify-design.sh` wired into CI |
| 05 | Competency Artifact (`output/SKILL.md`) | [steps/05-competency-skill.md](steps/05-competency-skill.md) | Structured `output/SKILL.md` citing a real commit SHA from your history, with the kit build and library workflow |

## Layer Mapping: Figma Kit and Svelte Code

| Rank | ui8kit/design kit layer | Svelte code layer | May import from |
| --- | --- | --- | --- |
| 0 | Foundations | `design/tokens.json`, `design/skin.json` | nothing |
| 1 | Primitives (atoms) | `atoms/` | foundations |
| 2 | Components (molecules) | `components/` | atoms |
| 3 | Patterns (organisms) | `organisms/` | atoms, components |
| 4 | Templates (page sections) | `blocks/` | atoms, components, organisms |
| 5 | Screens | `screens/` | every layer below |

## From Skin to Figma Library

`ui8kit/design` compiles `skins/*.json` and the atomic packages into a spec JSON, and the engine writes `figma/<app>.fig`, `figma/<app>.manifest.json` (sources, skins, components with levels, SHA-256) and PNG previews. Every file (`kit.fig`, `marketing.fig`, `dashboard.fig`, `commerce.fig`, `cabinet.fig`) has the same kit pages and identical component names, so an app file can be relinked to the published `kit.fig` library with **Swap library**. Colours are semantic variables with **Light** and **Dark** Theme modes, so components never hard-code a colour and work in both modes.

## Supported Git Platforms

Every platform executes the exact same `sh verify/run.sh` script:

| Platform | CI Adapter |
| --- | --- |
| GitHub Actions | `.github/workflows/verify.yml` |
| SourceCraft CI | `.sourcecraft/ci.yaml` |
| GitLab CI | `.gitlab-ci.yml` |
| Gitea Actions | `.gitea/workflows/verify.yml` |
| Local machine | `sh verify/run.sh` |

## Repository Structure

```text
.
├── AGENTS.md                  # Machine-readable instructions for AI coding agents
├── course.json                # Course metadata and step manifest
├── starter/figma-spec.json    # ui8kit/design kit export: your single source of truth
├── steps/                     # Step-by-step guides (01 through 05)
├── verify/run.sh              # Pure POSIX verification oracle
├── design/                    # You create: audit.md, tokens.json, skin.json
├── atoms/ components/ organisms/ blocks/ screens/ content/   # You create: Svelte 5 layers
└── output/                    # Your verified competency artifact (output/SKILL.md)
```

## Completion Criterion

Running `sh verify/run.sh` prints:

```text
5/5 PASSED — COURSE COMPLETED
```

and exits with code `0`, with `output/SKILL.md` committed on `main`.

## License

MIT — see [`LICENSE`](LICENSE).

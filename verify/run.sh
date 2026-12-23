#!/bin/sh
set -u

PASS_COUNT=0
TOTAL_STEPS=5
NEXT_STEP=""
ERR=""

record_pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '[PASS] Step %s: %s\n' "$1" "$2"
}

record_fail() {
  if [ -z "$NEXT_STEP" ]; then
    NEXT_STEP="$3"
  fi
  printf '[FAIL] Step %s: %s -- %s\n' "$1" "$2" "$4"
}

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf 'ERROR: verify/run.sh must be executed inside a git repository.\n' >&2
  exit 1
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT" || exit 1

SPEC="starter/figma-spec.json"
TMP_ROOT="${TMPDIR:-/tmp}/gc-ui8kit-verify-$$"
cleanup() { rm -rf "$TMP_ROOT"; }
trap cleanup EXIT INT TERM
mkdir -p "$TMP_ROOT" || exit 1

# ------------------------------------------------------------------
# Shared helpers
# ------------------------------------------------------------------
svelte_files() {
  for d in "$@"; do
    [ -d "$d" ] && find "$d" -type f -name '*.svelte'
  done
}

tracked() {
  git ls-files --error-unmatch "$1" >/dev/null 2>&1
}

need_files() {
  for f in "$@"; do
    if [ ! -f "$f" ]; then
      ERR="$f not found"
      return 1
    fi
    if ! tracked "$f"; then
      ERR="$f exists but is not committed (git add + git commit)"
      return 1
    fi
  done
  return 0
}

section_of() {
  awk -v h="$2" '/^## /{p=($0=="## " h); next} p' "$1"
}

imports_of() {
  grep -E "from ['\"]" "$1" | sed -e "s/.*from ['\"]\([^'\"]*\)['\"].*/\1/"
}

has_import() {
  imports_of "$1" | grep -q "$2"
}

RAW_TAG_RE='<(a|article|aside|button|div|footer|form|h[1-6]|header|img|input|li|main|nav|ol|p|section|select|span|svg|ul)([[:space:]/>]|$)'
HEX_RE='#[0-9a-fA-F]{3,8}([^0-9A-Za-z-]|$)'
FUNC_COLOR_RE='(rgb|rgba|hsl|hsla|oklch)\('
PALETTE_RE='(bg|text|border|ring|fill|stroke|from|to|via)-(slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose)-[0-9]'
BW_RE='(bg|text|border)-(white|black)([^A-Za-z-]|$)'
STYLE_RE='(^|[[:space:]])style='
ARB_RE='[a-z]-\[[^]]*\]'
HALF_RE='(^|[^A-Za-z0-9-])-?(gap-x|gap-y|gap|space-x|space-y|px|py|pt|pb|pl|pr|mx|my|mt|mb|ml|mr|p|m|w|h|size)-[0-9]+\.5([^0-9]|$)'
ODD_RE='(^|[^A-Za-z0-9-])-?(gap-x|gap-y|gap|space-x|space-y|px|py|pt|pb|pl|pr|mx|my|mt|mb|ml|mr|p|m)-(1|3|5|7|9|11|13|15)([^0-9./A-Za-z-]|$)'
SEMANTIC_RE='(bg|text|border|ring)-(background|foreground|card|primary|primary-foreground|secondary|muted|muted-foreground|accent|accent-foreground|destructive|border|ring)([^A-Za-z-]|$)'

# scan_tokens FILES...: tokens only, no inline style, 8+4 spacing (odd steps only in Button and Badge)
scan_tokens() {
  [ $# -gt 0 ] || return 0
  if grep -En "$HEX_RE" "$@" | grep -v 'href=' | grep -q .; then ERR="hex colour found (use semantic tokens such as bg-primary)"; return 1; fi
  if grep -Eq "$FUNC_COLOR_RE" "$@"; then ERR="functional colour (rgb/hsl/oklch) found (use semantic tokens)"; return 1; fi
  if grep -Eq "$PALETTE_RE" "$@"; then ERR="palette colour class found (use semantic tokens)"; return 1; fi
  if grep -Eq "$BW_RE" "$@"; then ERR="white/black colour class found (use semantic tokens)"; return 1; fi
  if grep -Eq "$STYLE_RE" "$@"; then ERR="inline style attribute found"; return 1; fi
  if grep -Eq "$ARB_RE" "$@"; then ERR="arbitrary [value] class found"; return 1; fi
  if grep -Eq "$HALF_RE" "$@"; then ERR="half-step spacing/size class found (for example gap-1.5)"; return 1; fi
  NC=""
  for f in "$@"; do
    case "$f" in
      */Button.svelte|*/Badge.svelte) ;;
      *) NC="$NC $f" ;;
    esac
  done
  if [ -n "$NC" ] && grep -Eq "$ODD_RE" $NC; then
    ERR="odd (4px) spacing step outside controls: $(grep -El "$ODD_RE" $NC | head -n 1)"
    return 1
  fi
  return 0
}

# scan_raw FILES...: no raw native tags (compose atoms instead)
scan_raw() {
  [ $# -gt 0 ] || return 0
  if grep -Eq "$RAW_TAG_RE" "$@"; then
    ERR="raw native tag in $(grep -El "$RAW_TAG_RE" "$@" | head -n 1) (compose atoms instead)"
    return 1
  fi
  return 0
}

# check_imports LAYER ALLOWED_ERE: relative imports must stay inside the allowed lower layers
check_imports() {
  layer="$1"
  allowed="$2"
  for f in $(svelte_files "$layer"); do
    for target in $(imports_of "$f" | grep '^\.'); do
      if [ "$allowed" = "NONE" ] || ! printf '%s\n' "$target" | grep -Eq "$allowed"; then
        ERR="dependency direction violated: $f imports $target"
        return 1
      fi
    done
  done
  return 0
}

AL_ATOMS='NONE'
AL_COMPONENTS='^\.\./(atoms|content)/'
AL_ORGANISMS='^\.\./(atoms|components|content)/'
AL_BLOCKS='^\.\./(atoms|components|organisms|content)/'
AL_SCREENS='^\.\./(atoms|components|organisms|blocks|content)/'

# ------------------------------------------------------------------
# Step 01: Figma Layout Audit & Design Tokens Extraction
# ------------------------------------------------------------------
node_id() {
  sed -n "s|.*\"id\": *\"\([^\"]*\)\", *\"name\": *\"$1\".*|\1|p" "$SPEC" | head -n 1
}

# spec_color ROLE MODE: raw value of the Skin variable color/ROLE/MODE (MODE = light|dark)
spec_color() {
  tr -d ' \t\r\n' < "$SPEC" | sed -n "s|.*\"name\":\"color/$1/$2\",\"type\":\"COLOR\",\"values\":{\"Pulse\":\"\([^\"]*\)\"}.*|\1|p" | tr 'A-F' 'a-f'
}

# spec_scalar NAME: value of a spacing variable or radius style entry named NAME
spec_scalar() {
  sed -n "s|.*\"name\": *\"$1\", *\"value\": *\([0-9]*\).*|\1|p" "$SPEC" | head -n 1
}

# mode_obj FILE GROUP MODE: text of the flat object "MODE": { ... }; with GROUP, search inside the
# "GROUP": { ... } object first (brace matching, so key order does not matter)
mode_obj() {
  tr -d ' \t\r\n' < "$1" | awk -v grp="$2" -v mode="$3" '
    function obj(s, key,    k, i, d, j, c) {
      k = "\"" key "\":{"
      i = index(s, k)
      if (i == 0) return ""
      i += length(k)
      d = 1
      for (j = i; j <= length(s); j++) {
        c = substr(s, j, 1)
        if (c == "{") d++
        else if (c == "}") { d--; if (d == 0) return substr(s, i, j - i) }
      }
      return ""
    }
    { s = s $0 }
    END {
      if (grp != "") s = obj(s, grp)
      print obj(s, mode)
    }'
}

json_str() {
  printf '%s' "$1" | sed -n "s|.*\"$2\":\"\([^\"]*\)\".*|\1|p" | tr 'A-F' 'a-f'
}

ROLES13="background foreground card primary primary-foreground secondary muted muted-foreground accent accent-foreground destructive border ring"
SKIN_ROLES="background foreground card card-foreground popover popover-foreground primary primary-foreground secondary secondary-foreground muted muted-foreground accent accent-foreground destructive destructive-foreground border input ring"

spec_num() {
  sed -n "s|.*\"name\": *\"$1\".*\"$2\": *\([0-9]*\).*|\1|p" "$SPEC" | head -n 1
}

audit_has() {
  # audit_has SECTION NAME: the section lists the node name and its Figma id
  sec="$(section_of design/audit.md "$1")"
  id="$(node_id "$2")"
  if [ -z "$id" ]; then
    ERR="internal: node $2 is missing from $SPEC"
    return 1
  fi
  if ! printf '%s\n' "$sec" | grep -q "$2" || ! printf '%s\n' "$sec" | grep -qF "$id"; then
    ERR="design/audit.md section '## $1' must list $2 with its Figma id ($id)"
    return 1
  fi
  return 0
}

step01() {
  need_files design/audit.md design/tokens.json design/skin.json || return 1
  [ -f "$SPEC" ] || { ERR="$SPEC not found"; return 1; }

  for pair in "Atoms:Button" "Atoms:Badge" "Atoms:Text" "Atoms:Title" \
    "Components:StatCard" "Components:NavItem" "Components:PricingCard" \
    "Organisms:Header" "Organisms:Footer" \
    "Blocks:HeroBlock" "Blocks:FeaturesBlock" "Blocks:PricingBlock" \
    "Screens:ProductScreen" \
    "Off-grid findings:Button" "Off-grid findings:NavItem" "Off-grid findings:PricingCard"; do
    audit_has "${pair%%:*}" "${pair#*:}" || return 1
  done

  # layer mapping: ui8kit/design kit layers (Figma pages) -> Svelte code layers, plus the kit pages
  grep -q '^## Layer mapping$' design/audit.md || { ERR="design/audit.md is missing the section '## Layer mapping'"; return 1; }
  LM="$(section_of design/audit.md "Layer mapping")"
  for pair in "Foundations:design/tokens.json" "Foundations:design/skin.json" "Primitives:atoms/" \
    "Components:components/" "Patterns:organisms/" "Templates:blocks/" "Screens:screens/"; do
    fig="${pair%%:*}"
    code="${pair#*:}"
    printf '%s\n' "$LM" | grep -F "$fig" | grep -qF "$code" \
      || { ERR="'## Layer mapping' must map the ui8kit/design layer '$fig' to '$code' on one line"; return 1; }
  done
  for page in "Cover" "Read Me" "Changelog" "Themes"; do
    printf '%s\n' "$LM" | grep -qF "$page" || { ERR="'## Layer mapping' must list the kit page '$page' (kit pages of ui8kit/design)"; return 1; }
  done

  TF="$(tr -d ' \t\r\n' < design/tokens.json)"
  printf '%s' "$TF" | grep -q '"grid":"8+4"' || { ERR='design/tokens.json must declare "grid": "8+4"'; return 1; }
  printf '%s' "$TF" | grep -q '"skin":"pulse"' || { ERR='design/tokens.json must declare "skin": "pulse" (the skin id in starter/figma-spec.json)'; return 1; }
  for grp in color typography radius spacing; do
    printf '%s' "$TF" | grep -q "\"$grp\":{" || { ERR="design/tokens.json is missing the \"$grp\" group"; return 1; }
  done

  # colour roles in both Theme modes (Light and Dark), exact hex parity with the Skin variables
  for mode in light dark; do
    OBJ="$(mode_obj design/tokens.json color "$mode")"
    [ -n "$OBJ" ] || { ERR="design/tokens.json needs \"color\": { \"$mode\": { ... } } with the semantic roles of the $mode mode"; return 1; }
    for role in $ROLES13; do
      want="$(spec_color "$role" "$mode")"
      [ -n "$want" ] || { ERR="internal: color/$role/$mode missing from $SPEC"; return 1; }
      got="$(json_str "$OBJ" "$role")"
      if [ -z "$got" ]; then ERR="color role '$role' missing in design/tokens.json color.$mode"; return 1; fi
      if [ "$got" != "$want" ]; then ERR="color role '$role' ($mode) must be $want (Skin variable color/$role/$mode), found $got"; return 1; fi
    done
  done
  LB="$(json_str "$(mode_obj design/tokens.json color light)" background)"
  DB="$(json_str "$(mode_obj design/tokens.json color dark)" background)"
  [ "$LB" != "$DB" ] || { ERR="color.light.background and color.dark.background must differ (two real Theme modes)"; return 1; }

  # design/skin.json: the ui8kit/design skin format (skins/*.json, skins/skin.schema.json)
  SF="$(tr -d ' \t\r\n' < design/skin.json)"
  printf '%s' "$SF" | grep -q '"id":"pulse"' || { ERR='design/skin.json must declare "id": "pulse"'; return 1; }
  printf '%s' "$SF" | grep -q '"name":"Pulse"' || { ERR='design/skin.json must declare "name": "Pulse"'; return 1; }
  printf '%s' "$SF" | grep -q '"radius":10[,}]' || { ERR='design/skin.json must declare the base "radius": 10 (--radius, radius-lg)'; return 1; }
  for pair in "sans:Inter" "mono:JetBrains Mono"; do
    tr -d '\t\r\n' < design/skin.json | grep -Eq "\"fonts\" *: *\{[^}]*\"${pair%%:*}\" *: *\"${pair#*:}\"" || { ERR="design/skin.json fonts.${pair%%:*} must be \"${pair#*:}\""; return 1; }
  done
  for pair in "normal:Regular" "medium:Medium" "semibold:SemiBold" "bold:Bold"; do
    printf '%s' "$SF" | grep -q "\"fontStyles\":{[^}]*\"${pair%%:*}\":\"${pair#*:}\"" || { ERR="design/skin.json fontStyles.${pair%%:*} must be \"${pair#*:}\""; return 1; }
  done
  for mode in light dark; do
    SOBJ="$(mode_obj design/skin.json "" "$mode")"
    [ -n "$SOBJ" ] || { ERR="design/skin.json needs a \"$mode\" colour object"; return 1; }
    TOBJ="$(mode_obj design/tokens.json color "$mode")"
    for role in $SKIN_ROLES; do
      want="$(spec_color "$role" "$mode")"
      got="$(json_str "$SOBJ" "$role")"
      if [ -z "$got" ]; then ERR="skin role '$role' missing in design/skin.json $mode"; return 1; fi
      if [ "$got" != "$want" ]; then ERR="skin role '$role' ($mode) must be $want (Skin variable color/$role/$mode), found $got"; return 1; fi
    done
    for role in $ROLES13; do
      [ "$(json_str "$SOBJ" "$role")" = "$(json_str "$TOBJ" "$role")" ] || { ERR="design/skin.json and design/tokens.json disagree on '$role' ($mode)"; return 1; }
    done
    for sh in xs sm md lg; do
      printf '%s' "$SF" | grep -q "\"shadows\":{.*\"$mode\":{[^}]*\"$sh\":\"" || { ERR="design/skin.json shadows.$mode.$sh is missing"; return 1; }
    done
  done

  # typography scale: sizes from Figma text styles, line heights on the 8 px grid
  for pair in "xs:text-xs/medium" "sm:text-sm/normal" "base:text-base/normal" "lg:text-lg/normal" "xl:text-xl/semibold" "2xl:text-2xl/semibold" "3xl:text-3xl/bold" "4xl:text-4xl/bold"; do
    key="text-${pair%%:*}"
    style="${pair#*:}"
    for field in fontSize lineHeight; do
      want="$(spec_num "$style" "$field")"
      got="$(printf '%s' "$TF" | sed -n "s|.*\"$key\":{[^}]*\"$field\":\([0-9]*\).*|\1|p")"
      if [ -z "$got" ]; then ERR="typography token '$key' needs numeric $field"; return 1; fi
      if [ "$got" != "$want" ]; then ERR="typography token '$key' $field must be $want (Figma text style $style), found $got"; return 1; fi
    done
    lh="$(printf '%s' "$TF" | sed -n "s|.*\"$key\":{[^}]*\"lineHeight\":\([0-9]*\).*|\1|p")"
    if [ $((lh % 8)) -ne 0 ]; then ERR="typography token '$key' lineHeight $lh is off the 8 px grid"; return 1; fi
  done

  # radius scale: derived from the skin base radius (x0.6, x0.8, x1, x1.4)
  for pair in "sm:radius-sm" "md:radius-md" "lg:radius-lg" "xl:radius-xl"; do
    want="$(spec_scalar "${pair#*:}")"
    got="$(printf '%s' "$TF" | sed -n "s|.*\"radius\":{[^}]*\"${pair%%:*}\":\([0-9]*\).*|\1|p")"
    if [ "$got" != "$want" ]; then ERR="radius token '${pair%%:*}' must be $want (radius variable ${pair#*:}), found '$got'"; return 1; fi
  done

  # 8+4 spacing scale: space-N = N x 4 px, nothing else
  printf '%s' "$TF" | sed -n 's|.*"spacing":{\([^}]*\)}.*|\1|p' | tr ',' '\n' > "$TMP_ROOT/spacing.txt"
  for n in 1 2 3 4 6 8 12 16 24; do
    grep -q "^\"space-$n\":$((n * 4))\$" "$TMP_ROOT/spacing.txt" || { ERR="spacing token space-$n must equal $((n * 4))"; return 1; }
    want="$(printf '%s' "$(tr -d ' \t\r\n' < "$SPEC")" | sed -n "s|.*\"name\":\"space/$n\",\"type\":\"FLOAT\",\"values\":{\"8+4\":\([0-9]*\)}.*|\1|p")"
    [ "$want" = "$((n * 4))" ] || { ERR="internal: spacing variable space/$n in $SPEC is not $((n * 4))"; return 1; }
  done
  while read -r line; do
    [ -n "$line" ] || continue
    key="$(printf '%s' "$line" | sed -n 's|^"space-\([0-9]*\)":[0-9]*$|\1|p')"
    val="$(printf '%s' "$line" | sed -n 's|^"space-[0-9]*":\([0-9]*\)$|\1|p')"
    if [ -z "$key" ] || [ -z "$val" ] || [ "$val" -ne $((key * 4)) ]; then
      ERR="invalid spacing token $line (expected \"space-N\": N x 4)"
      return 1
    fi
  done < "$TMP_ROOT/spacing.txt"

  git log --format='%s' -- design/audit.md design/tokens.json design/skin.json | grep -Eq '^(feat|docs|chore|refactor|style|build)(\([^)]+\))?!?: .+' \
    || { ERR="no Conventional Commit (for example 'feat(design): ...') touches design/audit.md, design/tokens.json or design/skin.json"; return 1; }
  return 0
}

# ------------------------------------------------------------------
# Step 02: Atoms & Components Decomposition
# ------------------------------------------------------------------
step02() {
  need_files atoms/Box.svelte atoms/Block.svelte atoms/Text.svelte atoms/Title.svelte atoms/Button.svelte \
    atoms/Badge.svelte atoms/Link.svelte components/StatCard.svelte components/NavItem.svelte components/PricingCard.svelte || return 1

  for f in $(svelte_files atoms components); do
    grep -q '\$props()' "$f" || { ERR="$f must declare its prop contract with Svelte 5 \$props()"; return 1; }
  done

  grep -q 'variant' atoms/Button.svelte && grep -q 'size' atoms/Button.svelte || { ERR="atoms/Button.svelte needs variant and size props"; return 1; }
  for h in h-8 h-10 h-12; do
    grep -Eq "(^|[^A-Za-z0-9-])$h([^0-9./A-Za-z-]|\$)" atoms/Button.svelte || { ERR="atoms/Button.svelte must define control height $h (32, 40, 48 px)"; return 1; }
  done
  if grep -Eq '(^|[^A-Za-z0-9-])h-(9|11)([^0-9./A-Za-z-]|$)' atoms/Button.svelte; then
    ERR="atoms/Button.svelte uses an off-grid height (h-9 is 36 px, h-11 is 44 px)"
    return 1
  fi
  grep -q 'variant' atoms/Badge.svelte || { ERR="atoms/Badge.svelte needs a variant prop"; return 1; }
  grep -q 'tag' atoms/Text.svelte || { ERR="atoms/Text.svelte needs a tag prop"; return 1; }
  grep -q 'tag' atoms/Block.svelte || { ERR="atoms/Block.svelte needs a tag prop (landmarks)"; return 1; }
  grep -Eq '(^|[^A-Za-z0-9_])as([^A-Za-z0-9_]|$)' atoms/Title.svelte || { ERR="atoms/Title.svelte needs an 'as' prop (heading level 1 to 6)"; return 1; }
  for lvl in h1 h2 h3 h4 h5 h6; do
    grep -q "$lvl" atoms/Title.svelte || { ERR="atoms/Title.svelte must be able to render $lvl"; return 1; }
  done

  for f in components/StatCard.svelte components/NavItem.svelte components/PricingCard.svelte; do
    has_import "$f" '\.\./atoms/' || { ERR="$f must be composed from atoms (import from ../atoms/)"; return 1; }
    grep -Eq "$SEMANTIC_RE" "$f" || { ERR="$f must use semantic token classes (for example bg-card, text-muted-foreground)"; return 1; }
  done
  has_import components/PricingCard.svelte 'atoms/Button' || { ERR="components/PricingCard.svelte must reuse atoms/Button"; return 1; }
  has_import components/StatCard.svelte 'atoms/Badge' || { ERR="components/StatCard.svelte must reuse atoms/Badge"; return 1; }

  check_imports atoms "$AL_ATOMS" || return 1
  check_imports components "$AL_COMPONENTS" || return 1
  scan_raw $(svelte_files components) || return 1
  scan_tokens $(svelte_files atoms components) || return 1
  return 0
}

# ------------------------------------------------------------------
# Step 03: Organisms & Blocks Assembly
# ------------------------------------------------------------------
step03() {
  need_files organisms/Header.svelte organisms/Footer.svelte blocks/HeroBlock.svelte blocks/FeaturesBlock.svelte blocks/PricingBlock.svelte || return 1

  has_import organisms/Header.svelte 'components/NavItem' || { ERR="organisms/Header.svelte must compose components/NavItem"; return 1; }
  has_import organisms/Header.svelte 'atoms/Button' || { ERR="organisms/Header.svelte must compose atoms/Button"; return 1; }
  has_import organisms/Footer.svelte 'atoms/' || { ERR="organisms/Footer.svelte must compose atoms"; return 1; }
  for a in Button Badge Title Text; do
    has_import blocks/HeroBlock.svelte "atoms/$a" || { ERR="blocks/HeroBlock.svelte must compose atoms/$a"; return 1; }
  done
  has_import blocks/FeaturesBlock.svelte 'components/StatCard' || { ERR="blocks/FeaturesBlock.svelte must compose components/StatCard"; return 1; }
  has_import blocks/FeaturesBlock.svelte 'atoms/Title' || { ERR="blocks/FeaturesBlock.svelte must compose atoms/Title"; return 1; }
  has_import blocks/PricingBlock.svelte 'components/PricingCard' || { ERR="blocks/PricingBlock.svelte must compose components/PricingCard"; return 1; }
  has_import blocks/PricingBlock.svelte 'atoms/Title' || { ERR="blocks/PricingBlock.svelte must compose atoms/Title"; return 1; }

  check_imports organisms "$AL_ORGANISMS" || return 1
  check_imports blocks "$AL_BLOCKS" || return 1
  scan_raw $(svelte_files organisms blocks) || return 1
  scan_tokens $(svelte_files organisms blocks) || return 1

  grep -Eq '(^|[^A-Za-z0-9-])(md|lg):' $(svelte_files blocks) || { ERR="blocks must use responsive (md: or lg:) classes"; return 1; }
  return 0
}

# ------------------------------------------------------------------
# Step 04: Full Screen + Design Contract Validator & CI
# ------------------------------------------------------------------
MUT="$TMP_ROOT/mutant"

fresh_mutant() {
  rm -rf "$MUT"
  mkdir -p "$MUT" || return 1
  for d in atoms components organisms blocks screens content; do
    [ -d "$d" ] && cp -R "$d" "$MUT/$d"
  done
  return 0
}

edit_all() {
  # edit_all SED_EXPR DIR...
  expr="$1"
  shift
  for d in "$@"; do
    for f in $(svelte_files "$MUT/$d"); do
      sed "$expr" "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    done
  done
}

insert_import() {
  f="$MUT/$1"
  awk -v l="$2" 'BEGIN{d=0} {print} /<script/ && !d {print "  " l; d=1} END{ if(!d) print "<script>\n" l "\n</script>" }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}

append_markup() {
  printf '\n%s\n' "$2" >> "$MUT/$1"
}

# expect_reject NAME: the learner's validator must exit non-zero on the mutated copy
expect_reject() {
  if sh starter/verify-design.sh "$MUT" >/dev/null 2>&1; then
    ERR="starter/verify-design.sh accepted a broken design (mutation: $1); it must exit non-zero"
    return 1
  fi
  return 0
}

mutation_suite() {
  fresh_mutant && insert_import components/StatCard.svelte 'import Hero from "../blocks/HeroBlock.svelte";' && expect_reject "component imports a block (upward import)" || return 1
  fresh_mutant && insert_import atoms/Button.svelte 'import Card from "../components/StatCard.svelte";' && expect_reject "atom imports a component (upward import)" || return 1
  fresh_mutant && append_markup blocks/HeroBlock.svelte '<Box class="p-3"></Box>' && expect_reject "odd 4px step p-3 outside a control" || return 1
  fresh_mutant && append_markup blocks/FeaturesBlock.svelte '<Box class="gap-2.5"></Box>' && expect_reject "half step gap-2.5" || return 1
  fresh_mutant && append_markup blocks/PricingBlock.svelte '<Box class="w-[13px]"></Box>' && expect_reject "arbitrary value w-[13px]" || return 1
  fresh_mutant && edit_all 's/aria-label/data-label/g' organisms blocks screens && expect_reject "landmarks lost their aria-label" || return 1
  fresh_mutant && edit_all 's/tag="footer"/tag="div"/g' organisms blocks screens && expect_reject "footer landmark removed" || return 1
  fresh_mutant && edit_all 's/as={2}/as={4}/g' components organisms blocks screens && expect_reject "heading level skipped (h1 then h3/h4)" || return 1
  fresh_mutant && append_markup blocks/FeaturesBlock.svelte '<Title as={1}>x</Title>' && expect_reject "second h1" || return 1
  return 0
}

check_screen_contract() {
  composed="$(svelte_files organisms blocks screens)"
  for lm in header main footer section; do
    grep -Eq "tag=\"$lm\"" $composed || { ERR="landmark tag=\"$lm\" not found in organisms, blocks or screens"; return 1; }
  done
  grep -Eq 'tag="main"' screens/ProductScreen.svelte || { ERR="screens/ProductScreen.svelte must render the main landmark"; return 1; }
  [ "$(cat $composed | grep -Ec 'tag="main"')" -eq 1 ] || { ERR="exactly one main landmark is allowed"; return 1; }
  for f in $composed; do
    if grep -Eq 'tag="(header|footer|section|main|nav|aside)"' "$f" && ! grep -Eq 'aria-label(ledby)?=' "$f"; then
      ERR="$f has a landmark without aria-label or aria-labelledby"
      return 1
    fi
  done
  headed="$(svelte_files components organisms blocks screens)"
  [ "$(cat $headed | grep -Ec 'as=\{1\}')" -eq 1 ] || { ERR="exactly one Title as={1} (h1) is required"; return 1; }
  grep -Eq 'as=\{2\}' $headed || { ERR="at least one Title as={2} (h2) is required"; return 1; }
  grep -Eq 'as=\{3\}|headingLevel' $headed || { ERR="at least one level 3 heading (h3) is required"; return 1; }
  if grep -Eq 'as=\{[456]\}' $headed; then
    ERR="keep the heading hierarchy h1 -> h2 -> h3 on this screen"
    return 1
  fi
  return 0
}

step04() {
  need_files screens/ProductScreen.svelte starter/verify-design.sh || return 1
  for f in organisms/Header organisms/Footer blocks/HeroBlock blocks/FeaturesBlock blocks/PricingBlock; do
    has_import screens/ProductScreen.svelte "$f.svelte" || { ERR="screens/ProductScreen.svelte must import $f.svelte"; return 1; }
  done
  check_imports screens "$AL_SCREENS" || return 1
  scan_raw screens/ProductScreen.svelte || return 1
  scan_tokens $(svelte_files screens) || return 1
  check_screen_contract || return 1

  [ -x starter/verify-design.sh ] || { ERR="starter/verify-design.sh must be executable (chmod +x)"; return 1; }
  head -n 1 starter/verify-design.sh | grep -q '^#!/bin/sh' || { ERR="starter/verify-design.sh must start with '#!/bin/sh'"; return 1; }
  sh starter/verify-design.sh . >/dev/null 2>&1 || { ERR="sh starter/verify-design.sh exited non-zero on the clean design"; return 1; }
  mutation_suite || return 1

  for wf in .github/workflows/verify.yml .gitverse/workflows/verify.yaml .sourcecraft/ci.yaml .gitlab-ci.yml .gitea/workflows/verify.yml; do
    if [ -f "$wf" ] && grep -q 'starter/verify-design\.sh' "$wf"; then
      return 0
    fi
  done
  ERR="an active CI workflow YAML must run 'starter/verify-design.sh'"
  return 1
}

# ------------------------------------------------------------------
# Step 05: Competency Artifact (output/SKILL.md)
# ------------------------------------------------------------------
step05() {
  need_files output/SKILL.md || return 1
  grep -q '^# UI8Kit Atomic Design & Figma Competency' output/SKILL.md || { ERR="output/SKILL.md missing heading '# UI8Kit Atomic Design & Figma Competency'"; return 1; }
  for h in "Verified Workflow" "Token Mapping" "Layer Dependency Rules" "Kit and Library" "Key Commands" "CI Integration" "Completion Evidence"; do
    grep -q "^## $h\$" output/SKILL.md || { ERR="output/SKILL.md missing heading '## $h'"; return 1; }
  done

  tm="$(section_of output/SKILL.md "Token Mapping")"
  printf '%s\n' "$tm" | grep -q 'primary' && printf '%s\n' "$tm" | grep -q 'space-' && printf '%s\n' "$tm" | grep -q '8+4' \
    || { ERR="'## Token Mapping' must mention a colour role (primary), the space-N tokens and the 8+4 grid"; return 1; }

  ld="$(section_of output/SKILL.md "Layer Dependency Rules")"
  for w in atoms components organisms blocks screens; do
    printf '%s\n' "$ld" | grep -qi "$w" || { ERR="'## Layer Dependency Rules' must name the layer '$w'"; return 1; }
  done
  printf '%s\n' "$ld" | grep -Eq -e '->|→' || { ERR="'## Layer Dependency Rules' must show the dependency direction with '->'"; return 1; }

  kl="$(section_of output/SKILL.md "Kit and Library")"
  for w in "manifest.json" "Swap library" "kit.fig" "Light" "Dark"; do
    printf '%s\n' "$kl" | grep -qF "$w" || { ERR="'## Kit and Library' must mention '$w' (how ui8kit/design builds .fig + manifest.json and shares one library)"; return 1; }
  done

  section_of output/SKILL.md "Key Commands" | grep -q 'verify-design\.sh' || { ERR="'## Key Commands' must include starter/verify-design.sh"; return 1; }
  section_of output/SKILL.md "CI Integration" | grep -Eq 'verify-design\.sh|verify/run\.sh' || { ERR="'## CI Integration' must mention the CI step you wired"; return 1; }

  ev="$(section_of output/SKILL.md "Completion Evidence")"
  for f in design/tokens.json starter/verify-design.sh screens/ProductScreen.svelte; do
    full="$(git log --diff-filter=A --format=%H -- "$f" 2>/dev/null | tail -n 1)"
    [ -n "$full" ] || continue
    short="$(printf '%s' "$full" | cut -c1-7)"
    if printf '%s\n' "$ev" | grep -q "$short"; then
      return 0
    fi
  done
  ERR="'## Completion Evidence' must include the real 7+ char SHA of the commit that added design/tokens.json, starter/verify-design.sh or screens/ProductScreen.svelte"
  return 1
}

run_step() {
  ERR=""
  if "$4"; then
    record_pass "$1" "$2"
  else
    record_fail "$1" "$2" "$3" "$ERR"
  fi
}

run_step "01" "Figma Layout Audit & Design Tokens Extraction" "steps/01-figma-audit-and-tokens.md" step01
run_step "02" "Atoms & Components Decomposition" "steps/02-atoms-and-components.md" step02
run_step "03" "Organisms & Blocks Assembly" "steps/03-organisms-and-blocks.md" step03
run_step "04" "Full Screen & Design Contract Validator" "steps/04-screen-and-validator.md" step04
run_step "05" "Competency Artifact (output/SKILL.md)" "steps/05-competency-skill.md" step05

printf '\n'
if [ "$PASS_COUNT" -eq "$TOTAL_STEPS" ]; then
  printf '%d/%d PASSED — COURSE COMPLETED\n' "$PASS_COUNT" "$TOTAL_STEPS"
  exit 0
else
  printf '%d/%d PASSED — Next step: %s\n' "$PASS_COUNT" "$TOTAL_STEPS" "$NEXT_STEP"
  exit 1
fi

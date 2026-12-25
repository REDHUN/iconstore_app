#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# Fails the build when a raw visual value appears in lib/ outside lib/theme/.
#
# The redesign's one non-negotiable rule is that no colour, font size, radius,
# shadow or duration is written inside a screen or a widget: everything comes
# from a token, so the brand can be changed by editing lib/theme/app_palette.dart
# and nothing else. This script is what keeps that true.
#
# Colour literals are already at zero and stay there: one is a failure.
#
# The other four categories came into the redesign with a backlog — 362 font
# sizes, 56 durations and 14 shadows were written at call sites before the
# theme layer existed. They are cleared screen by screen as each phase lands,
# so instead of failing on all of them the script holds a baseline in
# tool/theme_token_baseline.txt and fails if a count goes *up*. A phase that
# clears a category lowers its baseline; when a baseline reaches 0 the category
# is locked for good.
#
# It also enforces one accessibility rule that is greppable: an icon-only
# button must carry a name. A bare IconButton with no tooltip announces itself
# to a screen reader as "button" and nothing else, and four of them shipped
# that way before this check existed. Unlike the categories above there is no
# baseline for it — it starts at zero and stays there.
#
#   tool/check_theme_tokens.sh             # enforce
#   tool/check_theme_tokens.sh --report    # print counts, always exit 0
#   tool/check_theme_tokens.sh --update    # rewrite the baseline after a phase
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail
cd "$(dirname "$0")/.."

MODE="${1:-enforce}"
BASELINE=tool/theme_token_baseline.txt

# lib/theme/ owns every raw value. lib/core/colors/legacy_colors.dart,
# lib/core/design.dart and lib/core/theme.dart are the deprecated alias layer:
# they hold no literals of their own, only names that resolve into lib/theme/,
# and they shrink to nothing as screens migrate.
mapfile -t SCOPE < <(find lib -name '*.dart' -not -path 'lib/theme/*')

# key|label|pattern. A key is never renamed: the baseline is keyed on it.
CHECKS=(
  "color_literal|Color(0x… literals|Color\(0x"
  "material_colors|Colors.* references (transparent excepted)|(?<![A-Za-z0-9_])Colors\.(?!transparent)"
  "hex_string|hex colour strings|'#[0-9a-fA-F]{6,8}'"
  "shadow|BoxShadow / non-zero elevation|(BoxShadow|Shadow\()|elevation:\s*[1-9]"
  "font_size|literal fontSize|fontSize:\s*[0-9]"
  "duration|literal Duration|Duration\((milliseconds|seconds|minutes):\s*[0-9]"
)

declare -A LIMIT
if [ -f "$BASELINE" ]; then
  while IFS='=' read -r k v; do
    case "$k" in ''|\#*) continue ;; esac
    LIMIT[$k]=$v
  done < "$BASELINE"
fi

declare -A COUNT
declare -A HITS
for check in "${CHECKS[@]}"; do
  IFS='|' read -r key label pattern <<< "$check"
  hits=$(grep -nP "$pattern" "${SCOPE[@]}" 2>/dev/null || true)
  COUNT[$key]=$(printf '%s' "$hits" | grep -c . || true)
  HITS[$key]="$hits"
done

if [ "$MODE" = "--update" ]; then
  {
    echo "# The most raw visual values lib/ may hold outside lib/theme/, per"
    echo "# category. Written by tool/check_theme_tokens.sh --update at the end"
    echo "# of a redesign phase. A number may only ever go down; 0 locks the"
    echo "# category for good."
    for check in "${CHECKS[@]}"; do
      IFS='|' read -r key _ _ <<< "$check"
      echo "$key=${COUNT[$key]}"
    done
  } > "$BASELINE"
  echo "baseline written to $BASELINE"
  cat "$BASELINE"
  exit 0
fi

fail=0
echo "── raw visual values in lib/ outside lib/theme/ ──"
for check in "${CHECKS[@]}"; do
  IFS='|' read -r key label pattern <<< "$check"
  n=${COUNT[$key]}
  limit=${LIMIT[$key]:-0}
  if [ "$n" -gt "$limit" ]; then
    echo "✗ $label: $n (baseline $limit)"
    printf '%s\n' "${HITS[$key]}" | head -20 | sed 's/^/    /'
    [ "$n" -gt 20 ] && echo "    … and $((n - 20)) more"
    fail=1
  elif [ "$n" -lt "$limit" ]; then
    echo "↓ $label: $n (baseline $limit — run --update to lock the gain in)"
  else
    echo "✓ $label: $n"
  fi
done

# ── an icon-only button has to have a name ──────────────────────────────────
# Looks ahead past the arguments rather than at one line, because the tooltip
# is usually several lines below the opening paren, and a comment explaining it
# can push it further still. The window stops at the next IconButton so a
# tooltip belonging to a sibling is never counted for this one.
echo
echo "── accessibility ──"
unlabelled=$(perl -0777 -ne '
  while (/\bIconButton\(/g) {
    my $start = pos();
    my $window = substr($_, $start, 1200);
    $window =~ s/\bIconButton\(.*//s;
    next if $window =~ /\btooltip\s*:/;
    my $line = 1 + (() = substr($_, 0, $start) =~ /\n/g);
    print "$ARGV:$line: IconButton with no tooltip\n";
  }
' "${SCOPE[@]}" 2>/dev/null || true)
n_unlabelled=$(printf '%s' "$unlabelled" | grep -c . || true)
if [ "$n_unlabelled" -gt 0 ]; then
  echo "✗ IconButton with no tooltip: $n_unlabelled"
  printf '%s\n' "$unlabelled" | sed 's/^/    /'
  echo "    A tooltip is the only name a glyph-only button has. Add one."
  fail=1
else
  echo "✓ every IconButton names itself: 0 unlabelled"
fi

echo
echo "── migration progress: call sites still on the deprecated alias layer ──"
for name in LegacyColors IconPalette IconColors IconBrand IconType IconSpace IconRadius IconSize; do
  n=$(grep -oP "(?<![A-Za-z0-9_])$name\." "${SCOPE[@]}" 2>/dev/null | grep -c . || true)
  printf '  %-14s %s\n' "$name" "$n"
done
files=$(grep -lP '(?<![A-Za-z0-9_])(LegacyColors|IconPalette|IconColors|IconBrand)\.' "${SCOPE[@]}" 2>/dev/null | grep -c . || true)
echo "  files          $files"

[ "$MODE" = "--report" ] && exit 0
exit $fail

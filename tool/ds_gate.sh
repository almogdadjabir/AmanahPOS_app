#!/usr/bin/env bash
# Design-system gate: reports raw Flutter widgets, hex colours and hardcoded
# sizes in app code. Usage: tool/ds_gate.sh [path ...]   (default: lib)
# Exit 1 when any violation is found. Package code and the theme bridge are exempt.
cd "$(dirname "$0")/.." || exit 2
paths=("${@:-lib}")
EXCL=(--exclude-dir=l10n --exclude=app_localizations*.dart --exclude=firebase_options.dart)
fail=0
# Files that render a physical artefact (printed paper, PDF) carry a
# `ds-gate: exempt` comment with the reason and are skipped.
EXEMPT=$(grep -rl 'ds-gate: exempt' lib --include='*.dart' 2>/dev/null | paste -sd'|' -)
check() { # name regex
  local out
  out=$(grep -rnE "${EXCL[@]}" --include='*.dart' "$2" "${paths[@]}" 2>/dev/null | grep -v '^lib/theme/')
  # Sizes written through the design system (ds.space(12), ds.dp(8), DsSpace.md) are fine.
  if [ "${3:-}" = sizes ]; then out=$(echo "$out" | grep -vE 'ds\.(space|radius|dp)|context\.dp|DsSpace\.|DsRadius\.'); fi
  # DsIcon(size: 16) takes a design-frame value (scaled inside); bare "size: N," lines are icon sizes.
  if [ "${3:-}" = sizes ]; then out=$(echo "$out" | grep -vE ':[0-9]+: +size: [0-9]+,$'); fi
  if [ -n "$EXEMPT" ]; then out=$(echo "$out" | grep -vE "^($EXEMPT):"); fi
  out=$(echo "$out" | sed '/^$/d')
  if [ -n "$out" ]; then
    printf '== %s: %s\n' "$1" "$(echo "$out" | wc -l | tr -d ' ')"
    echo "$out" | head -${GATE_LINES:-5}
    fail=1
  fi
}
check "raw Text"            '(^|[^A-Za-z_.])Text\(|Text\.rich\('
check "raw Icon"            '(^|[^A-Za-z_.])Icon\(|IconButton\('
check "raw Scaffold/AppBar" '(^|[^A-Za-z_.])(Scaffold|AppBar|SliverAppBar|BottomNavigationBar|NavigationBar|FloatingActionButton)\('
check "raw buttons"         '(^|[^A-Za-z_.])(ElevatedButton|TextButton|OutlinedButton|FilledButton|CupertinoButton|InkWell|GestureDetector)(\.[a-z]+)?\('
check "raw inputs"          '(^|[^A-Za-z_.])(TextField|TextFormField|CupertinoTextField|Switch|Checkbox|Radio|Slider|DropdownButton)(\.[a-z]+)?\('
check "raw feedback"        '(CircularProgressIndicator|LinearProgressIndicator|CupertinoActivityIndicator|(^|[^A-Za-z_])AlertDialog|showDialog|showModalBottomSheet|showCupertino|(^|[^A-Za-z])SnackBar\(|ScaffoldMessenger|(^|[^A-Za-z_.])Divider\(|ListTile\()'
check "hex colour"          'Color\(0x|Color\.fromARGB|Color\.fromRGBO|(^|[^A-Za-z])Colors\.'
check "raw TextStyle"       'TextStyle\(|\.copyWith\(fontSize|fontWeight:'
check "legacy theme"        'appColors|AppColors\.|AppSpacing\.|AppTextStyles\.|AppDims\.|Theme\.of\(context\)\.(textTheme|colorScheme)'
check "hardcoded size"      '(EdgeInsets\.(all|symmetric|only|fromLTRB)|BorderRadius\.circular|Radius\.circular|SizedBox)\([^)]*[0-9]' sizes
check "hardcoded dims"      '(width|height|size|radius|fontSize|spacing|runSpacing): *[0-9]' sizes
check "raw animate"         '(^[[:space:]]*\.animate\()|(\)\.animate\([[:space:]]*(delay|onPlay|effects|\)))'
[ $fail = 0 ] && echo "ds gate: clean"
exit $fail

#!/usr/bin/env bash
# Print the optimized GIMPLE of a glibc_cc.sh dump compactly: function bodies only, without
# declarations, debug statements or repeated location annotations.
# Use: bash show_gimple.sh e_log-fma [function-name-regex]
f=/tmp/glibc-dumps/$1.c.254t.optimized
pat=${2:-.}
awk -v pat="$pat" '
  /^;; Function / { show = ($3 ~ pat); if (show) print; next }
  !show { next }
  /^  [a-z_A-Z].* [a-zA-Z_0-9.]+;$/ && !/=/ && !/goto/ && !/return/ { next }
  /# DEBUG/ { next }
  /^$/ { next }
  { print }
' "$f" | sed -E 's/\[[^]]*\/([a-z_0-9.-]+\.[ch]):([0-9]+):[0-9]+( discrim [0-9]+)?\]/[\1:\2]/g; s/\[[^]]*\.(c|h|tbl):[0-9]+:[0-9]+( discrim [0-9]+)?\] //g' | sed -E 's/= (\[[a-z_0-9.-]+:[0-9]+\] )+/= /'

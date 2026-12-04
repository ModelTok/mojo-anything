#!/usr/bin/env bash
# Negative control: rebuild with every `_fma` (a multiply-add GCC fused) unfused and rerun the
# FMA-variant functions. Mismatches here show the harness can see a wrong fusion decision.
set -euo pipefail
cd "$(dirname "$0")"
cp libm.mojo /tmp/libm.mojo.keep
trap 'cp /tmp/libm.mojo.keep libm.mojo' EXIT
python3 - <<'EOF'
s = open("libm.mojo").read()
old = '''    """A multiply-add GCC fused when it built the `-mfma` variant (one `vfmadd`)."""
    return a.fma(b, c)'''
assert old in s
s = s.replace(old, '''    return a * b + c''')
open("libm.mojo", "w").write(s)
EOF
bash build.sh exp log pow expm1 log1p sin cos tan atan atan2 asin acos 2>&1 | grep -v MISMATCH || true

#!/usr/bin/env bash
# Compile one glibc 2.39 libm source with the flags glibc's build uses (taken from a configured
# build tree in /tmp/glibc-build), writing the assembly and GCC's final GIMPLE (with source
# lines) to /tmp/glibc-dumps. The `.FMA` calls in the GIMPLE are the multiply-adds GCC fused.
# Use: bash glibc_cc.sh sysdeps/x86_64/fpu/multiarch/e_exp-fma.c [extra gcc flags]
set -euo pipefail
src="$1"; shift
SRC=/tmp/glibc-git
OBJ=/tmp/glibc-build
out=/tmp/glibc-dumps
mkdir -p "$out"
base=$(basename "$src" .c)
dir=$(dirname "$src")
cd "$SRC/math"
extra=()
case "$base" in
  *-fma) extra=(-mfma -mavx2) ;;
esac
I="-I../include -I$OBJ/math -I$OBJ -I../sysdeps/unix/sysv/linux/x86_64/64 -I../sysdeps/unix/sysv/linux/x86_64/include -I../sysdeps/unix/sysv/linux/x86_64 -I../sysdeps/unix/sysv/linux/x86/include -I../sysdeps/unix/sysv/linux/x86 -I../sysdeps/x86/nptl -I../sysdeps/unix/sysv/linux/wordsize-64 -I../sysdeps/x86_64/nptl -I../sysdeps/unix/sysv/linux/include -I../sysdeps/unix/sysv/linux -I../sysdeps/nptl -I../sysdeps/pthread -I../sysdeps/gnu -I../sysdeps/unix/inet -I../sysdeps/unix/sysv -I../sysdeps/unix/x86_64 -I../sysdeps/unix -I../sysdeps/posix -I../sysdeps/x86_64/64 -I../sysdeps/x86_64/fpu/multiarch -I../sysdeps/x86_64/fpu -I../sysdeps/x86/fpu -I../sysdeps/x86_64/multiarch -I../sysdeps/x86_64 -I../sysdeps/x86/include -I../sysdeps/x86 -I../sysdeps/ieee754/float128 -I../sysdeps/ieee754/ldbl-96/include -I../sysdeps/ieee754/ldbl-96 -I../sysdeps/ieee754/dbl-64 -I../sysdeps/ieee754/flt-32 -I../sysdeps/wordsize-64 -I../sysdeps/ieee754 -I../sysdeps/generic -I.. -I../libio -I."
gcc "$SRC/$src" -S -std=gnu11 -fgnu89-inline -O2 -Wall -fmerge-all-constants -frounding-math \
  -fno-stack-protector -fno-common -fmath-errno -fPIC -fcf-protection -ftls-model=initial-exec \
  "${extra[@]}" $I -D_LIBC_REENTRANT -include $OBJ/libc-modules.h -DMODULE_NAME=libm \
  -include ../include/libc-symbols.h -DPIC -DSHARED -DTOP_NAMESPACE=glibc \
  -fdump-tree-optimized-lineno -dumpdir "$out/" -o "$out/$base.s" "$@"
gcc "$SRC/$src" -c -std=gnu11 -fgnu89-inline -O2 -fmerge-all-constants -frounding-math -fno-stack-protector -fno-common -fmath-errno -fPIC -fcf-protection "${extra[@]}" $I -D_LIBC_REENTRANT -include $OBJ/libc-modules.h -DMODULE_NAME=libm -include ../include/libc-symbols.h -DPIC -DSHARED -DTOP_NAMESPACE=glibc -o "$out/$base.o" "$@"
ls "$out/$base"* | head

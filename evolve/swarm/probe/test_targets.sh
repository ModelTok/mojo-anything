#!/usr/bin/env bash
# Test programs in the existing EnergyPlus build and what they link.
B=~/github/EnergyPlus/build
grep -oE '^build Products/[A-Za-z0-9_.-]*test[A-Za-z0-9_.-]*: [A-Z_]*EXECUTABLE[A-Za-z_]*' $B/build.ninja | sort -u
ls $B/Products | grep -i test
grep -c 'add_test' $B/CTestTestfile.cmake 2>/dev/null
find $B -name CTestTestfile.cmake | xargs grep -h 'add_test(' 2>/dev/null | wc -l
find $B -name CTestTestfile.cmake | xargs grep -ohE 'add_test\([^ ]+' 2>/dev/null | sed 's/add_test(//; s/\..*//; s/[-_][0-9].*//' | cut -c1-30 | sort | uniq -c | sort -rn | head -12
grep -E '^set\((BUILD_TESTING|ENABLE_GTEST)' $B/CMakeCache.txt 2>/dev/null; grep -E '^(BUILD_TESTING|ENABLE_GTEST_DEBUG_MODE|BUILD_FORTRAN|LINK_WITH_PYTHON|ENABLE_PYTHON|BUILD_PACKAGE)' $B/CMakeCache.txt

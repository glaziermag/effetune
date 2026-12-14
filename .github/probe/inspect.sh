#!/bin/bash
# usage: inspect.sh ELF... -> ISA note, newest GLIBC version, v3-only instruction counts
for f in "$@"; do
  [ -f "$f" ] || continue
  file -b "$f" | grep -q ELF || continue
  echo "== $(basename "$f") ($(stat -c %s "$f") bytes, sha256 $(sha256sum "$f" | cut -c1-16))"
  isa=$(readelf -n "$f" | grep -i 'x86 ISA needed' | sed 's/^ *//')
  echo "   ISA note: ${isa:-none}"
  echo "   newest GLIBC: $(objdump -T "$f" | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1)"
  echo "   GLIBC_2.43 symbols: $(objdump -T "$f" | grep 'GLIBC_2\.43' | awk '{print $NF}' | sort -u | tr '\n' ' ')"
  echo "   .comment: $(readelf -p .comment "$f" 2>/dev/null | grep -o -E '(GCC|clang|Ubuntu clang)[^]]*' | sort -u | head -3 | tr '\n' ';')"
  dis=$(objdump -d --no-show-raw-insn "$f")
  fma=$(grep -c -E $'\tvfn?m(add|sub)' <<<"$dis")
  avx2=$(grep -c -E $'\t(vpbroadcast|vperm2i128|vpermq|vpermd|vinserti128|vextracti128|vpgather|vpmaskmov|vpsllv|vpsrlv|vpsrav)' <<<"$dis")
  bmi=$(grep -c -E $'\t(shlx|shrx|sarx|rorx|andn|bzhi|pdep|pext|mulx|bextr|blsi|blsr|blsmsk) ' <<<"$dis")
  vex=$(grep -c -E $'\tv[a-z]' <<<"$dis")
  echo "   insns: FMA=$fma AVX2=$avx2 BMI1/2=$bmi any-VEX=$vex"
done

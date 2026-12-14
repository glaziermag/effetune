#!/bin/bash
# runs inside ubuntu:26.04 (glibc 2.43, baseline amd64 variant); repo mounted at /w, artifacts at /w/bins/<set>
set -u
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null && apt-get install -y -qq nodejs qemu-user >/dev/null 2>&1
grep PRETTY /etc/os-release; ldd --version | head -1; echo "node $(node --version)"; qemu-x86_64 --version | head -1
apt-config dump | grep -i variant || echo "apt variant: none (baseline amd64)"
for set in shipped built-ubuntu-latest built-ubuntu-24.04; do
  for cpu in IvyBridge Haswell; do
    for i in 1 2; do
      d=/tmp/p-$set-$cpu-$i; rm -rf "$d"; mkdir -p "$d/linux-unpacked/resources/audio-engine"
      for n in effetune-audio-engine effetune-audio-engine-v3 effetune-plugin-host; do
        chmod +x "/w/bins/$set/$n"
        printf '#!/bin/sh\nexec qemu-x86_64 -cpu %s /w/bins/%s/%s "$@"\n' "$cpu" "$set" "$n" > "$d/linux-unpacked/resources/audio-engine/$n"
        chmod +x "$d/linux-unpacked/resources/audio-engine/$n"
      done
      cp /w/native/audio-engine/THIRD_PARTY_NOTICES.txt "$d/linux-unpacked/resources/audio-engine/"
      out=$(node /w/tools/verify-audio-engine-package.mjs "$d" 2>&1); rc=$?
      echo "[$set cpu=$cpu run$i] project smoke (tools/verify-audio-engine-package.mjs) rc=$rc :: $(echo "$out" | grep -v '^ *at ' | grep -E 'passed|Error|ISA|GLIBC|code|signal|expected|actual' | head -5 | tr '\n' ' ' | cut -c1-420)"
      timeout 20 qemu-x86_64 -cpu "$cpu" "/w/bins/$set/effetune-audio-engine" --backend null </dev/null >/tmp/o 2>/tmp/e; r=$?
      echo "    raw baseline engine: rc=$r stdout_bytes=$(wc -c </tmp/o) stderr=$(head -c 200 /tmp/e | tr '\n' ' ')"
      timeout 20 qemu-x86_64 -cpu "$cpu" "/w/bins/$set/effetune-audio-engine-v3" --backend null </dev/null >/tmp/o 2>/tmp/e; r=$?
      echo "    raw v3 engine:       rc=$r stdout_bytes=$(wc -c </tmp/o) stderr=$(head -c 200 /tmp/e | tr '\n' ' ')"
    done
  done
done

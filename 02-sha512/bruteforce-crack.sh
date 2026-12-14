#!/bin/bash

# working directory
wd="$(pwd)"

# Brute-force (mask) attack: try every combination of lowercase letters and
# digits, length 1 to 8 (36^8 ~= 2.8*10^12 candidates, about a minute on a
# single consumer GPU). --potfile-disable forces hashcat to actually
# compute every hash instead of instantly reusing results already known
# from the dictionary attack (crack-hashes.sh shares the same hashes.txt),
# so the timing reflects a real brute force.
# -d 1: GPU only (device #2 is a slow CPU/OpenCL fallback; mixing it in
# actually reduces total throughput due to workload-balancing overhead).
# -O: optimized kernels (faster, limited to passwords <= 32 chars, fine here).
# Passwords outside this mask (e.g. a 9+ char or mixed-case password) are
# expected to stay uncracked here: each extra character multiplies the
# keyspace by 36, quickly making brute force impractical for a live demo.
# hashcat's -o only appends newly cracked hashes; without clearing it first,
# cracked-bruteforce.txt would accumulate duplicate entries across runs
# (e.g. rehearsal + live demo) instead of reflecting only the latest attack.
rm -f "$wd/cracked-bruteforce.txt"
hashcat -d 1 -O -m 1700 -a 3 -1 ?l?d --increment --increment-min 1 --increment-max 8 \
  --potfile-disable --outfile-format 1,2 -o "$wd/cracked-bruteforce.txt" \
  "$wd/hashes.txt" "?1?1?1?1?1?1?1?1"

echo "Output will be saved to: $wd/cracked-bruteforce.txt"

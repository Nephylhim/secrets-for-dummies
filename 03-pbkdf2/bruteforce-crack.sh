#!/bin/bash

# working directory
wd="$(pwd)"

# Brute-force (mask) attack: try every combination of lowercase letters and
# digits, length 1 to 4 only (unlike the length-1-to-8 masks in
# 01-md5/02-sha512). PBKDF2's 220 000 iterations make each candidate
# ~500 000x slower to test here (~8.4 kH/s measured on an RTX 4080, vs tens
# of GH/s for raw MD5/SHA-512): the same 1-8 mask would take years, and even
# length 5 alone (36^5 candidates) is already ~2h. Capping at length 4 keeps
# this a live, few-minutes demo, at the cost of cracking nothing here (the
# shortest password, "admin", is 5 chars) — which is itself the point: a
# slow algorithm makes brute force impractical even for very short keyspaces.
# --potfile-disable forces hashcat to actually compute every hash instead of
# instantly reusing results already known from the dictionary attack
# (crack-hashes.sh shares the same hashes.txt), so the timing reflects a
# real brute force.
# -d 1: GPU only (device #2 is a slow CPU/OpenCL fallback; mixing it in
# actually reduces total throughput due to workload-balancing overhead).
# hashcat's -o only appends newly cracked hashes; without clearing it first,
# cracked-bruteforce.txt would accumulate duplicate entries across runs
# (e.g. rehearsal + live demo) instead of reflecting only the latest attack.
# Mode 12100 also refuses to attack several hashes sharing the same salt in
# one run (see crack-hashes.sh) — every line here uses the same (empty)
# salt by design, so a single mask run across all of hashes.txt errors out
# instead of running. This check only exists in hashcat >=~6.2.7 (merged
# upstream March 2023, github.com/hashcat/hashcat/issues/3641); on an
# older build (e.g. Ubuntu's apt package, stuck on 6.2.6 from Sept 2022)
# the original single multi-hash run below still works fine and is faster.
# Looping per hash like crack-hashes.sh would "fix" it on a newer hashcat,
# but would also multiply the runtime by 15 (each hash would re-walk the
# whole keyspace on its own), turning the "few-minutes" demo into hours.
# Instead we target just the first hash, which is "admin" — the password
# the comment above already calls out as the shortest (5 chars) and the
# one the demo is about; the other 14 would only repeat the same point.
target_hash="$(head -n 1 "$wd/hashes.txt")"
hashcat -d 1 -m 12100 -a 3 -1 ?l?d --increment --increment-min 1 --increment-max 4 \
  --potfile-disable --outfile-format 1,2 -o "$wd/cracked-bruteforce.txt" \
  "$target_hash" "?1?1?1?1"

echo "Output will be saved to: $wd/cracked-bruteforce.txt"

#!/bin/bash

# working directory
wd="$(pwd)"

# Brute-force (mask) attack: try every combination of lowercase letters and
# digits, length 1 to 8 (36^8 ~= 2.8*10^12 candidates, a couple of minutes
# on a single consumer GPU). --potfile-disable forces hashcat to actually
# compute every hash instead of instantly reusing results already known
# from the dictionary attack (crack-hashes.sh shares the same hashes.txt),
# so the timing reflects a real brute force.
# Passwords outside this mask (e.g. "finistdevs29": 12 chars, mixed case)
# are expected to stay uncracked here.
hashcat -m 0 -a 3 -1 ?l?d --increment --increment-min 1 --increment-max 8 \
  --potfile-disable --outfile-format 1,2 -o "$wd/cracked-bruteforce.txt" \
  "$wd/hashes.txt" "?1?1?1?1?1?1?1?1"

echo "Output will be saved to: $wd/cracked-bruteforce.txt"

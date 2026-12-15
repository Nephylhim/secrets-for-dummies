#!/bin/bash

# working directory
wd="$(pwd)"

# Mode 12100 (PBKDF2-HMAC-SHA512) refuses to attack several hashes that
# share the same salt in a single run ("This hash-mode plugin cannot crack
# multiple hashes with the same salt, please select one of the hashes.").
# Every line in hashes.txt shares the same (empty) salt by design here
# (see pbkdf2-command.sh — no salt is the whole point of this demo), so we
# attack each hash on its own line; the potfile still makes a repeated
# password resolve instantly on a later line.
# This check only exists in hashcat >=~6.2.7 (merged upstream March 2023,
# github.com/hashcat/hashcat/issues/3641); Ubuntu's apt package is stuck on
# 6.2.6 (Sept 2022, pre-fix) and never hits it, so a single multi-hash
# `hashcat -m 12100 -a 0 hashes.txt example.dict` call still works there.
# The per-hash loop below works on both old and new hashcat, so keep it.
# Read hashes.txt on fd 3, not stdin: hashcat reads its own stdin for
# interactive keypresses (s/p/b/c/f/q), and if the loop's `read` consumed
# hashes.txt on fd 0, hashcat would inherit that same fd and misread hash
# bytes as commands (quitting after the first hash almost immediately).
while IFS= read -r hash <&3; do
  [ -n "$hash" ] || continue
  hashcat -m 12100 -a 0 --outfile-format 1,2 "$hash" "$wd/../example.dict"
done 3< "$wd/hashes.txt"

# Hashcat remembers already-cracked hashes in its potfile and only writes
# newly found ones to -o during the attack above, so re-running this script
# against hashes already seen before would otherwise produce an empty/stale
# cracked.txt. --show dumps every known plaintext (old + new) instead.
rm -f "$wd/cracked.txt"
hashcat -m 12100 --show --outfile-format 1,2 -o "$wd/cracked.txt" "$wd/hashes.txt"

echo "Output will be saved to: $wd/cracked.txt"

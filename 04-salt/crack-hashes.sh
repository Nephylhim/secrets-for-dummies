#!/bin/bash

rm -f cracked.txt

# -m 12100 : PBKDF2-HMAC-SHA512, sel embarqué dans la ligne de hash
# (sha512:itérations:sel:hash)
hashcat -m 12100 -a 0 hashes.txt ../example.dict
rm -f cracked.txt
hashcat -m 12100 --show hashes.txt -o cracked.txt

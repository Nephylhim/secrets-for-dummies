#!/bin/bash

rm -f cracked.txt

# -m 1720 : sha512($salt.$pass)
hashcat -m 1720 -a 0 hashes.txt ../example.dict
rm -f cracked.txt
hashcat -m 1720 --show hashes.txt -o cracked.txt

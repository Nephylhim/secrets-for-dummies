#!/bin/bash
# Hash chaque mot de passe avec un sel aléatoire + PBKDF2-HMAC-SHA512
# (220 000 itérations, comme 03-pbkdf2) au lieu d'un simple sha512.
# Les mots de passe identiques sont volontairement répétés pour montrer
# que leurs hashs diffèrent malgré le même algorithme lent. gina utilise
# "finistdevs29" : ni le brute-force ni le dictionnaire seul (../example.dict,
# crack-hashes.sh) ne la cassent — voir mutation-crack.sh pour la suite.
# Format hashcat (-m 12100) : sha512:itérations:sel (b64):hash (b64)

rm -f hashes.txt

users=(alice:password bob:password carol:password dave:letmein erin:letmein frank:qwerty gina:finistdevs29)

printf '%-8s %-10s %-18s %s\n' login mdp sel hash
for entry in "${users[@]}"; do
  user="${entry%%:*}"
  pw="${entry#*:}"
  salt_hex=$(openssl rand -hex 8)
  read -r salt_b64 hash_b64 <<< "$(python3 -c "
import sys, hashlib, base64
pw, salt_hex = sys.argv[1].encode(), sys.argv[2]
salt = bytes.fromhex(salt_hex)
h = hashlib.pbkdf2_hmac('sha512', pw, salt, 220000, dklen=64)
print(base64.b64encode(salt).decode(), base64.b64encode(h).decode())
" "$pw" "$salt_hex")"
  printf '%-8s %-10s %-18s %s\n' "$user" "$pw" "$salt_hex" "${hash_b64:0:28}…"
  echo "sha512:220000:${salt_b64}:${hash_b64}" >> hashes.txt
done

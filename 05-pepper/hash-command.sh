#!/bin/bash
# Même scénario que 04-salt/ (sel + PBKDF2-HMAC-SHA512, 220 000 itérations),
# avec en plus un poivre (stratégie "après", cf. slide 2.16) : on hache
# normalement puis on "signe" le hash avec HMAC-SHA256(poivre, hash).
# Le poivre (pepper.secret) n'est jamais écrit dans hashes.txt : dans un
# vrai dump de BDD, l'attaquant récupère hashes.txt mais pas pepper.secret
# (coffre/HSM séparé).
# Format hashcat (-m 12100) : sha512:itérations:sel (b64):hash peppered (b64)

rm -f hashes.txt

pepper_hex="$(cat pepper.secret)"
users=(alice:password bob:password carol:password dave:letmein erin:letmein frank:qwerty)

printf '%-8s %-10s %-18s %s\n' login mdp sel hash
for entry in "${users[@]}"; do
  user="${entry%%:*}"
  pw="${entry#*:}"
  salt_hex=$(openssl rand -hex 8)
  read -r salt_b64 hash_b64 <<< "$(python3 -c "
import sys, hashlib, base64
pw, salt_hex, pepper_hex = sys.argv[1].encode(), sys.argv[2], sys.argv[3]
salt = bytes.fromhex(salt_hex)
pepper = bytes.fromhex(pepper_hex)
import hmac
pbkdf2_hash = hashlib.pbkdf2_hmac('sha512', pw, salt, 220000, dklen=64)
peppered = hmac.new(pepper, pbkdf2_hash, hashlib.sha256).digest()
print(base64.b64encode(salt).decode(), base64.b64encode(peppered).decode())
" "$pw" "$salt_hex" "$pepper_hex")"
  printf '%-8s %-10s %-18s %s\n' "$user" "$pw" "$salt_hex" "${hash_b64:0:28}…"
  echo "sha512:220000:${salt_b64}:${hash_b64}" >> hashes.txt
done

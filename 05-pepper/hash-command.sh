#!/bin/bash
# Même scénario que 04-salt/ (sel + PBKDF2-HMAC-SHA512, 220 000 itérations),
# avec en plus un poivre, stratégie "avant" (cf. slide 2.16) : le poivre est
# concaténé au mot de passe avant le PBKDF2, exactement comme mode 12100 le
# calcule déjà pour 04-salt/ (seule la chaîne hachée change). On choisit
# "avant" ici (et pas "après", pourtant recommandé OWASP/NIST) parce que
# hashcat n'a aucun mode "PBKDF2 puis HMAC avec une clé externe" : "avant"
# permet de garder une démo 100% hashcat, à pleine vitesse GPU — cf. la
# note sur la slide.
# Le poivre (pepper.secret) n'est jamais écrit dans hashes.txt : dans un
# vrai dump de BDD, l'attaquant récupère hashes.txt mais pas pepper.secret
# (coffre/HSM séparé).
# Format hashcat (-m 12100) : sha512:itérations:sel (b64):hash (b64)

rm -f hashes.txt

pepper="$(cat pepper.secret)"
users=(alice:password bob:password carol:password dave:letmein erin:letmein frank:qwerty)

printf '%-8s %-10s %-18s %s\n' login mdp sel hash
for entry in "${users[@]}"; do
  user="${entry%%:*}"
  pw="${entry#*:}"
  salt_hex=$(openssl rand -hex 8)
  read -r salt_b64 hash_b64 <<< "$(python3 -c "
import sys, hashlib, base64
pw, salt_hex, pepper = sys.argv[1].encode(), sys.argv[2], sys.argv[3]
salt = bytes.fromhex(salt_hex)
peppered_pw = pw + pepper.encode()
pbkdf2_hash = hashlib.pbkdf2_hmac('sha512', peppered_pw, salt, 220000, dklen=64)
print(base64.b64encode(salt).decode(), base64.b64encode(pbkdf2_hash).decode())
" "$pw" "$salt_hex" "$pepper")"
  printf '%-8s %-10s %-18s %s\n' "$user" "$pw" "$salt_hex" "${hash_b64:0:28}…"
  echo "sha512:220000:${salt_b64}:${hash_b64}" >> hashes.txt
done

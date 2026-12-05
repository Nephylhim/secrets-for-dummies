#!/bin/bash
# Hash chaque mot de passe avec un sel aléatoire : sha512(sel + mot de passe)
# Les mots de passe identiques sont volontairement répétés pour montrer
# que leurs hashs diffèrent. Format hashcat (-m 1720) : hash:sel

rm -f hashes.txt

users=(alice:password bob:password carol:password dave:letmein erin:letmein frank:qwerty)

printf '%-8s %-10s %-10s %s\n' login mdp sel hash
for entry in "${users[@]}"; do
  user="${entry%%:*}"
  pw="${entry#*:}"
  salt=$(openssl rand -hex 4)
  hash=$(echo -n "${salt}${pw}" | sha512sum | awk '{print $1}')
  printf '%-8s %-10s %-10s %s\n' "$user" "$pw" "$salt" "${hash:0:32}…"
  echo "${hash}:${salt}" >> hashes.txt
done

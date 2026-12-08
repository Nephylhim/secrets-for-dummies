#!/bin/bash
# Hash chaque mot de passe avec bcrypt, coût 10 (minimum recommandé OWASP),
# via le module Python "bcrypt" (pip, pas dans la stdlib — voir AGENT.md).
# bcrypt génère et embarque son propre sel aléatoire dans le hash
# ($2b$<coût>$<sel 22 car.><hash 31 car.>) : pas besoin de le gérer à part,
# contrairement à 04-salt/05-pepper (PBKDF2). Format hashcat : mode 3200.

rm -f hashes.txt

while IFS= read -r line; do
  python3 -c "
import sys, bcrypt
pw = sys.argv[1].encode()
print(bcrypt.hashpw(pw, bcrypt.gensalt(10)).decode())
" "$line" >> "hashes.txt"
done < "../passwords.txt"

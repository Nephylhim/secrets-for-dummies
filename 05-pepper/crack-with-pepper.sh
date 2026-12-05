#!/bin/bash
# Si l'attaquant obtient AUSSI le poivre (pepper.secret), par exemple via une
# seconde fuite ou une mauvaise séparation des secrets (cf. slide 2.14), il
# peut rejouer exactement le même calcul que hash-command.sh et retrouver
# les mots de passe : le poivre protège contre une fuite de la BDD seule,
# pas contre la fuite des deux secrets à la fois.
#
# hashcat ne propose pas de mode "PBKDF2 puis HMAC avec une clé externe" : on
# recalcule donc le candidat nous-mêmes en Python. ../common.dict est une
# petite liste de mots de passe courants (pas ../example.dict en entier,
# partagée avec les autres démos) pour que la démo reste rapide :
# hashlib.pbkdf2_hmac en pur Python tourne à ~10 H/s, bien plus lent que
# hashcat sur GPU (cf. 04-salt).

python3 - <<'EOF'
import hashlib, hmac, base64

with open("pepper.secret") as f:
    pepper = bytes.fromhex(f.read().strip())

with open("../common.dict") as f:
    words = [w.strip() for w in f if w.strip()]

targets = []
with open("hashes.txt") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        _, iterations, salt_b64, hash_b64 = line.split(":")
        targets.append((int(iterations), base64.b64decode(salt_b64), base64.b64decode(hash_b64)))

cracked = []
for iterations, salt, target_hash in targets:
    for word in words:
        pbkdf2_hash = hashlib.pbkdf2_hmac("sha512", word.encode(), salt, iterations, dklen=64)
        peppered = hmac.new(pepper, pbkdf2_hash, hashlib.sha256).digest()
        if peppered == target_hash:
            cracked.append(word)
            break

with open("cracked-with-pepper.txt", "w") as f:
    for word in cracked:
        f.write(word + "\n")

print(f"Recovered: {len(cracked)}/{len(targets)}")
for word in cracked:
    print(word)
EOF

#!/bin/bash
# gina (hashes.txt) a pour mot de passe "finistdevs29" = le mot "finistdevs"
# (../custom.dict, un mot propre à ce dépôt, absent de toute vraie fuite) +
# un suffixe "29" prévisible. Elle résiste au brute-force (12 car., hors du
# masque de 01-md5/bruteforce-crack.sh) et au dictionnaire pur de
# crack-hashes.sh (mot absent d'example.dict), même salée + PBKDF2. Mais un
# dictionnaire + règles de mutation adaptées suffit : ../best64.rule
# (slide 2.8, vendu avec hashcat, cf. ../AGENT.md) ne contient pas de règle
# "$2 $9", donc échoue ; ../rockyou-30000.rule (minée sur une vraie fuite)
# la contient (ligne 71) et casse le mot de passe. ../custom.dict contient
# aussi "finist" (pour 06-bcrypt/mutation-crack.sh, où un 7e mot de passe
# "finist29" existe) : inutile ici, gina est la seule entrée hors
# dictionnaire dans ce hashes.txt.
#
# On attaque le même hashes.txt que crack-hashes.sh (toutes les salariées,
# pas seulement gina) : alice/bob/carol/dave/erin/frank ne matchent aucun
# candidat "finistdevs"/"finist" + règle, donc seule gina est cassée ici.

wd="$(pwd)"
rm -f cracked-mutation.txt

# -d 1 : GPU uniquement (device #2 est un CPU/OpenCL de secours, bien plus
# lent). -S : génère les candidats côté hôte plutôt que sur le device —
# plus lent par candidat, mais hashcat le recommande justement pour ce cas
# (petit dictionnaire + grosse liste de règles) où la parallélisation GPU
# habituelle ne peut pas se remplir.
echo "=== Tentative avec best64.rule ==="
hashcat -d 1 -S -m 12100 -a 0 -r "$wd/../best64.rule" --potfile-disable \
  "$wd/hashes.txt" "$wd/../custom.dict"

echo
echo "=== Tentative avec rockyou-30000.rule ==="
hashcat -d 1 -S -m 12100 -a 0 -r "$wd/../rockyou-30000.rule" --potfile-disable \
  -o "$wd/cracked-mutation.txt" --outfile-format 2 \
  "$wd/hashes.txt" "$wd/../custom.dict"

echo
echo "Résultat :"
cat "$wd/cracked-mutation.txt" 2>/dev/null || echo "(non cassé)"

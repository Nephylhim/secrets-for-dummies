#!/bin/bash
# hashes.txt (06-bcrypt) contient 3 mots absents d'example.dict, propres à
# ce dépôt (../custom.dict) et résistant au dictionnaire pur de
# crack-hashes.sh : "finist29" ("finist" + suffixe "29"), "finistdev" et
# "finistdevs29" ("finistdevs" + suffixe "29", même mot que gina dans
# 04-salt/, ici en bcrypt). Comme pour 04-salt : ../best64.rule (slide 2.8)
# ne contient pas de règle "$2 $9", donc échoue ; ../rockyou-30000.rule
# (minée sur une vraie fuite) la contient (ligne 71) et casse "finist29" et
# "finistdevs29". Bonus : la même règle casse aussi "finistdev" en plus,
# pourtant absent de custom.dict — une règle "]" (ligne 52) supprime le
# dernier caractère de "finistdevs", donc une mutation peut aussi bien
# raccourcir qu'allonger un mot du dictionnaire.
#
# On attaque le même hashes.txt que crack-hashes.sh (les 15 mots de passe),
# pas seulement les entrées ci-dessus : les autres ne matchent aucun
# candidat "finist"/"finistdevs" + règle, donc seules elles sont cassées ici.

wd="$(pwd)"
rm -f cracked-mutation.txt

# -d 1 -S : voir 04-salt/mutation-crack.sh (même raisonnement : petit
# dictionnaire + grosse liste de règles, génération des candidats côté hôte).
echo "=== Tentative avec best64.rule ==="
hashcat -d 1 -S -m 3200 -a 0 -r "$wd/../best64.rule" --potfile-disable \
  "$wd/hashes.txt" "$wd/../custom.dict"

echo
echo "=== Tentative avec rockyou-30000.rule ==="
hashcat -d 1 -S -m 3200 -a 0 -r "$wd/../rockyou-30000.rule" --potfile-disable \
  -o "$wd/cracked-mutation.txt" --outfile-format 2 \
  "$wd/hashes.txt" "$wd/../custom.dict"

echo
echo "Résultat :"
cat "$wd/cracked-mutation.txt" 2>/dev/null || echo "(non cassé)"


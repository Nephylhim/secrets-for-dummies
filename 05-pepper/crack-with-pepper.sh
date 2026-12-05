#!/bin/bash
# Si l'attaquant obtient AUSSI le poivre (pepper.secret), par exemple via une
# seconde fuite ou une mauvaise séparation des secrets (cf. slide 2.14), il
# peut rejouer exactement le même calcul que hash-command.sh et retrouver
# les mots de passe : le poivre protège contre une fuite de la BDD seule,
# pas contre la fuite des deux secrets à la fois.
#
# hash-command.sh colle le poivre "avant" le mot de passe (poivre+mdp passés
# ensemble à PBKDF2), donc hashes.txt reste un mode 12100 standard : un
# attaquant qui a le poivre n'a qu'à l'ajouter au bout de chaque candidat
# du dictionnaire pour reconstituer exactement la même entrée. Pas de script
# de cassage maison : juste ../example.dict (le même dictionnaire que les
# autres démos) suffixé du poivre, passé à hashcat tel quel.

wd="$(pwd)"
pepper="$(cat pepper.secret)"
peppered_dict="$(mktemp)"
trap 'rm -f "$peppered_dict"' EXIT

sed "s/\$/${pepper}/" ../example.dict > "$peppered_dict"

rm -f cracked-with-pepper.txt
hashcat -m 12100 -a 0 --potfile-disable -o cracked-with-pepper.txt --outfile-format 2 \
  "$wd/hashes.txt" "$peppered_dict"

echo
echo "Résultat :"
if [[ -s cracked-with-pepper.txt ]]; then
  # Le poivre est suffixé à chaque candidat affiché : on le retire pour
  # n'afficher que le mot de passe réel.
  sed "s/${pepper}\$//" cracked-with-pepper.txt
else
  echo "(non cassé)"
fi

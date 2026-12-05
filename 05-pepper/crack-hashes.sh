#!/bin/bash
# Tentative de cassage SANS le poivre : un attaquant qui n'a que hashes.txt
# (le dump de la BDD) lance la même attaque par dictionnaire que 04-salt/.
# hashes.txt contient en réalité HMAC-SHA256(poivre, PBKDF2(...)) et non le
# PBKDF2 brut : aucun candidat ne peut jamais matcher, quel que soit le
# dictionnaire ou le temps passé — ce n'est pas une question de puissance de
# calcul, c'est cryptographiquement impossible sans le poivre.

rm -f cracked.txt

hashcat -m 12100 -a 0 hashes.txt ../example.dict
rm -f cracked.txt
hashcat -m 12100 --show hashes.txt -o cracked.txt
echo
echo "Résultat (attendu : vide, 0/6) :"
cat cracked.txt 2>/dev/null || echo "(rien, comme prévu)"

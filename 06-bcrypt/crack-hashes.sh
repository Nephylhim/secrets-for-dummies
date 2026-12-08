#!/bin/bash
# bcrypt embarque un sel aléatoire par hash (cf. hash-command.sh) : même un
# mot de passe répété (ex. "password") donne un hash différent à chaque
# ligne, et hashcat doit refaire tout le calcul (coût 10 = 2^10 tours de
# Blowfish) pour chaque sel distinct — pas de calcul partagé entre hashs
# comme pour un hash non salé (01-md5/02-sha512). D'où un débit bien plus
# faible (~4 kH/s mesuré sur RTX 4080) qu'un hash rapide, et un temps total
# qui grandit avec le nombre de hashs distincts, pas seulement la taille du
# dictionnaire.

rm -f cracked.txt

# -m 3200 : bcrypt $2*$ (Blowfish (Unix))
hashcat -m 3200 -a 0 hashes.txt ../example.dict
rm -f cracked.txt
hashcat -m 3200 --show hashes.txt -o cracked.txt

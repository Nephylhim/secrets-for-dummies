# TODO

- Petite mention "N'hésitez pas à m'interrompre" ?
- améliorer QR code youtube pour que l'url soit plus longue (et donc QR code plus fourni et ressemble à l'autre)
- Refaire partie 3 - AU-DELÀ DES MOTS DE PASSE
- Faire partie 4 ouverture
- AI
    - https://x.com/AnthropicAI/status/2128328091781226844
    - https://www.anthropic.com/news/joint-statement-post-quantum-cryptography
    - https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities
    - https://cyber.gouv.fr/actualites/avis-de-lanssi-sur-avancees-permises-par-lia-et-leur-impact-sur-la-cryptographie/#references
- vidéo de chaque démo pour avoir une solution de secours



# Abort

- Présenter *bcrypt* puis *Argon2id* après PBKDF2 (slide « Hash lent »), avec leurs paramètres (OWASP : Argon2id 19 Mio / 2 itérations / 1 ; bcrypt coût ≥ 10)
  - Ces slides citent déjà bcrypt/Argon2id (vitesses 2.4, entropie 2.11, migration 2.19, bons exemples 2.22, note Spring Security) : les présenter avant ou accepter la mention. Argon2id reste « non mesuré » (à mesurer avec `hashcat -b`)
  - Argon2 a un paramètre optionnel « secret » (poivre natif, RFC 9106 §3.1) : voir la speaker note de 2.16
- slide explication options hashcat utilisées
- Démo supplémentaire : Argon2 (bcrypt fait, `06-bcrypt/`, pas encore intégrée dans le fil narratif des slides)

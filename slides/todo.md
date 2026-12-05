# TODO

- Slide lien vers projet github
- Slide QR Code vers le PDF des slides
- Petite mention "N'hésitez pas à m'interrompre" ?
- Présenter *bcrypt* puis *Argon2id* après PBKDF2 (slide « Hash lent »), avec leurs paramètres (OWASP : Argon2id 19 Mio / 2 itérations / 1 ; bcrypt coût ≥ 10)
  - Ces slides citent déjà bcrypt/Argon2id (vitesses 2.4, entropie 2.10, migration 2.17, bons exemples 2.20, note Spring Security) : les présenter avant ou accepter la mention. Argon2id reste « non mesuré » (à mesurer avec `hashcat -b`)
  - Argon2 a un paramètre optionnel « secret » (poivre natif, RFC 9106 §3.1) : voir la speaker note de 2.15
- slide explication options hashcat utilisées
- Démos supplémentaires : bcrypt / Argon2
- Refaire partie 3 - AU-DELÀ DES MOTS DE PASSE
- Faire partie 4 ouverture
- slide présentation HSM/KMS
- AI
    - https://x.com/AnthropicAI/status/2128328091781226844
    - https://www.anthropic.com/news/joint-statement-post-quantum-cryptography
    - https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities
    - https://cyber.gouv.fr/actualites/avis-de-lanssi-sur-avancees-permises-par-lia-et-leur-impact-sur-la-cryptographie/#references
- vidéo de chaque démo pour avoir une solution de secours

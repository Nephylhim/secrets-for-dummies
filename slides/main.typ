#import "@preview/touying:0.8.0": *
#import "dummies-theme.typ": *

#show: dummies-theme.with(
  aspect-ratio: "16-9",
  config-info(
    title: [Secrets pour les nuls],
    subtitle: [Protéger des mots de passe, pas à pas (en les cassant)],
    author: [Thomas Coussot - Gabrielle Seng],
  ),
  ..if "notes" in sys.inputs { (config-common(show-notes-on-second-screen: right),) } else { () },
)
#set text(lang: "fr", size: 22pt)
#set raw(theme: none)

#let tbox(body, fill: white) = box(fill: fill, stroke: 2pt + black, inset: 0.5em, radius: 2pt, body)
#let mono(s, size: 0.7em) = text(font: "DejaVu Sans Mono", size: size, s)
#let db-table(..rows) = table(
  columns: 2,
  inset: 0.4em,
  stroke: 1.5pt + black,
  fill: (_, y) => if y == 0 { dy-yellow } else { white },
  align: left,
  ..rows,
)
#let arrow = text(size: 1.6em, weight: "black")[→]

// Affiche la zone (x, y, w, h) en pixels d'une image de iw pixels de large
#let crop(path, iw, x, y, w, h, width: 100%) = layout(size => {
  let cw = if type(width) == ratio { size.width * width } else { width }
  let s = cw / w
  box(clip: true, width: cw, height: h * s, align(top + left, pad(left: -x * s, top: -y * s, image(path, width: iw * s))))
})

// Surligne les caractères qui diffèrent entre deux chaînes de même longueur
#let diff-hex(a, b) = {
  let ca = a.clusters()
  let cb = b.clusters()
  for (i, c) in ca.enumerate() {
    if c == cb.at(i) { c } else { highlight(fill: dy-yellow, c) }
  }
}

#title-slide()

== Disclaimer

#side("1F6A7")[
  - Nous ne sommes *pas* des professionnels de la sécurité
  - Nous sommes développeurs
  - Ce que vous allez voir : une démarche pédagogique, pas un audit
]

#speaker-note[
  Interruptions ok.

  Précision de périmètre : ici, « secret » désigne la partie *authentification côté serveur* (comment une appli stocke et vérifie les mots de passe de ses utilisateurs), pas un gestionnaire de mots de passe grand public type Bitwarden/LastPass (qui, eux, chiffrent un coffre pour pouvoir *redonner* le mot de passe en clair à l'utilisateur — un besoin différent, cf. 2.1).
]

== Whoami

#grid(
  columns: (1fr, auto),
  column-gutter: 1.5em,
  align: horizon,
  [
    *Thomas Coussot*

    - Tech lead @ Accenture
    - Je chouchoute des produits, du besoin métier jusqu'au run (quand c'est possible)

    *Gabrielle Seng*

    - Étudiante en L3 informatique à l'UBO en reprise d'étude
  ],
  image("rsc/nous.jpg", height: 12em),
)

= 0 - Intro

== Combien de fuites par an ? (France)

#grid(
  columns: (1fr, 0.9fr),
  column-gutter: 1.5em,
  align: horizon,
  [
    #align(center)[
      #table(
        columns: 2,
        align: center,
        inset: 0.6em,
        stroke: 2pt + black,
        table.header[2024][2025],
        [5 629], [6 167 (record)],
      )

      violations de données personnelles notifiées à la CNIL
    ]

    #set text(size: 0.85em)
    - 1 incident sur 2 en 2025 relève d'un *piratage*
    - Les violations sont de plus en plus massives et impliquent souvent des prestataires
  ],
  image("rsc/pas-mal-non-cest-francais.jpg", width: 100%),
)

#v(1fr)
#text(size: 14pt)[Source : CNIL, #link("https://www.cnil.fr/fr/rapport-annuel-2025")[_Rapport annuel 2025_] (2024 : #link("https://www.cnil.fr/fr/rapport-annuel-2024")[_Rapport annuel 2024_]). Image : _La Classe américaine_ (mème)]

#speaker-note[
  Le piratage : ransomware, hameçonnage, vol d'identifiants, intrusion et vol de données, interception de données, etc.
]

== Combien de comptes piratés en 2025 ? (monde)

#grid(
  columns: (1fr, 1.1fr),
  column-gutter: 1.5em,
  align: horizon,
  [
    #align(center)[
      #text(size: 2em, weight: "black")[425,7 millions]

      de comptes piratés dans le monde en 2025
    ]

    #set text(size: 0.85em)
    - Soit environ *14 comptes compromis par seconde*
    - France : *40,3 millions* de comptes, 2#super[e] pays le plus touché (densité 12 fois la moyenne mondiale)
    - Plus grosse fuite française : Free Mobile (12,8 M de comptes)
  ],
  image("rsc/most_breached_countries_worldwide_in_2025.png", width: 100%),
)

#v(1fr)
#text(size: 14pt)[Source : Surfshark (CC BY 4.0), #link("https://surfshark.com/research/study/data-breach-recap-2025")[_Wrapping up 2025: global data breach statistics_]]

#speaker-note[
  Si question : sûrement que la France recense de grosses fuites de données (Free Mobile représente déjà une bonne partie de ces fuites). De plus, c'est un pays très ciblé et la numérisation des services publics augmente son exposition (les administrations sont le secteur le plus visé, à hauteur de 22,3 %). Enfin, il y a aussi des faiblesses de sécurité. Pour faire simple : la France est à la fois très ciblée et pas assez protégée, notamment dans le secteur public et chez les grands opérateurs qui détiennent des millions de comptes. Comme l'indicateur compte des comptes divulgués, quelques fuites massives suffisent à la placer tout en haut du classement.
]

== Combien de données exposées ?

#side("1F4E7", size: 5em)[
  - *84,8 milliards* de données personnelles exposées depuis 2004
  - dont *24 milliards* d'adresses e-mail (≈ 2,5 autres données associées à chaque e-mail)
  - *10,6 milliards* de comptes piratés depuis 2020, soit 44 % du total depuis 2004
]

#v(1fr)
#text(size: 14pt)[Source : Surfshark, #link("https://surfshark.com/research/data-breach-monitoring/statistics")[_Data breach monitoring statistics_]]

== Have I Been Pwned et les secrets dans le code

#grid(
  columns: (1fr, 1.2fr),
  column-gutter: 1.5em,
  align: horizon,
  [
    #set text(size: 0.8em)
    *Le site*
    - haveibeenpwned.com : vérifier si votre e-mail apparaît dans une fuite

    *Le constat côté dev*
    - On n'a pas toujours accès à un service de gestion de comptes (authentification + autorisation)
    - Du coup, on doit parfois gérer les secrets *dans le code*
  ],
  image("rsc/haveibeenpwned.png", width: 100%),
)

#v(1fr)
#text(size: 14pt)[Capture : #link("https://haveibeenpwned.com")[haveibeenpwned.com]]

#speaker-note[
  Note : ne jamais coder soi-même ses libs de sécurité (hash, crypto, authentification). Utiliser des libs éprouvées et maintenues, par exemple Spring Security côté Java, qui fournit déjà des encodeurs de mots de passe (bcrypt, Argon2, PBKDF2).
]

== Qu'est-ce qu'une CVE ?

#align(center)[
  #tbox[
    #set text(size: 0.9em)
    *CVE* (_Common Vulnerabilities and Exposures_) : identifiant unique attribué à une faille de sécurité connue publiquement dans un logiciel, un matériel ou un firmware.
  ]
]

#v(1em)
- Un numéro d'immatriculation pour chaque vulnérabilité publiée (ex. `CVE-2024-12345`)
- Contient : description de la faille, produit et versions touchées, références (avis éditeur, correctifs, rapports techniques)
- Attribuée par le MITRE, ou par une CNA (CVE Numbering Authority, éditeur/chercheur habilité à assigner des CVE sans passer par MITRE)

#speaker-note[
  Une CVE, c'est en quelque sorte un numéro d'immatriculation d'une vulnérabilité. Elle contient une description de la faille, le produit et les versions touchées, et des références (avis de l'éditeur, correctifs, rapports techniques, etc.).
]

== Combien de CVE par an ?

#let cve-data = (
  ("2020", 18363),
  ("2021", 20177),
  ("2022", 24999),
  ("2023", 28847),
  ("2024", 39924),
  ("2025", 48150),
  ("2026*", 117267),
)
#let cve-max = cve-data.map(d => d.at(1)).fold(0, (a, b) => calc.max(a, b))
#let cve-bar-max-height = 7em

#align(center)[
  #grid(
    columns: cve-data.len(),
    column-gutter: 0.8em,
    align: bottom + center,
    ..cve-data.map(d => {
      let year = d.at(0)
      let count = d.at(1)
      let h = cve-bar-max-height * count / cve-max
      stack(dir: ttb, spacing: 0.3em,
        text(size: 0.5em)[#count],
        box(width: 2.4em, height: h, fill: dy-yellow, stroke: 1.5pt + black),
        text(size: 0.55em, weight: "bold")[#year],
      )
    })
  )
]

#v(1fr)
#text(size: 14pt)[*2026 : donnée partielle (arrêtée au 13 décembre 2026)*. Source : #link("https://cve.0xosprey.com/stats/")[CVE Tracker] (données : #link("https://github.com/CVEProject/cvelistV5")[CVEProject/cvelistV5], MITRE)]

#speaker-note[
  De 18 000 CVE/an en 2020 à déjà 117 000+ en 2026 (pour une année encore incomplète) : le rythme de publication de vulnérabilités explose, en grande partie depuis la fédération des CNA (CVE Numbering Authorities) qui permet à de plus en plus d'éditeurs et de chercheurs d'assigner directement des CVE sans passer par MITRE. Ça ne veut pas dire que le logiciel devient moins sûr (meilleure détection/couverture aussi), mais ça illustre bien l'ampleur du sujet qu'on va creuser aujourd'hui : protéger des secrets face à un paysage de vulnérabilités en croissance rapide.
]

= 1 - Pourquoi sécuriser les secrets ?

== Base de données en clair, comment ça arrive ?

#side("1F5C4", size: 4.5em)[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 1.5em,
    [
      *Le risque*
      - Une fuite de la BDD = tous les mots de passe lisibles
      - Les utilisateurs réutilisent leurs mots de passe ailleurs
    ],
    [
      *Les causes*
      - Erreur de configuration
      - Mot de passe de BDD par défaut
      - Zero-day (exploitation d'une vulnérabilité inconnue)
    ],
  )
]

#speaker-note[
  Plan global : on part de la pire sécurité (base de données en clair) et on améliore étape par étape.
]

= 2 - Progressons petit à petit

== 2.1 - Chiffrement

- Ce qui se chiffre se déchiffre. Problème : qui a la *clé* lit *tous* les mots de passe, alors qu'on n'a jamais besoin de les relire, seulement de les *vérifier* (d'où le hash)

#speaker-note[
  Commençons par voir ce qu'est le chiffrement et s'il peut nous être utile ici. Le chiffrement a besoin d'une clé pour chiffrer une donnée et la déchiffrer ensuite. Dans le cas des mots de passe, on n'a pas besoin de déchiffrer : il suffit au serveur de vérifier une correspondance avec le hash du mot de passe (on le voit juste après), pas de déchiffrer le hash pour retrouver le mot de passe de base (ce n'est de toute façon pas possible avec la fonction de hash elle-même). Le problème ici, c'est qu'il existe une clé : si elle fuite, on retrouve la situation initiale (BDD en clair). On ne veut pas de réversibilité.

  Si on demande : le poivre (clé secrète ajoutée au hash) n'est pas une contradiction. Il sert juste à rendre le hash plus difficile à attaquer, rien ne permet de revenir au mot de passe.
]

#v(0.5em)
#align(center)[
  #grid(
    columns: (auto, auto, auto, auto, auto),
    column-gutter: 0.8em,
    align: horizon + center,
    [
      #text(size: 0.6em, weight: "bold")[BDD chiffrée]
      #db-table(
        [login], [mot de passe],
        mono[admin], mono[U2FsdGVkX19v8…],
        mono[alice], mono[U2FsdGVkX1+Qz…],
      )
    ],
    text(size: 1.2em, weight: "black")[+],
    [
      #image("rsc/icons/1F511.svg", height: 3em)
      #text(size: 0.6em, weight: "bold")[clé]
    ],
    text(size: 1.2em, weight: "black")[=],
    [
      #text(size: 0.6em, weight: "bold")[Fichier en clair]
      #db-table(
        [login], [mot de passe],
        mono[admin], mono[123456],
        mono[alice], mono[azerty],
      )
    ],
  )
]

== 2.2 - C'est quoi une fonction pure ?

- Même entrée → *toujours* la même sortie
- Aucun effet de bord (pas d'écriture, pas d'aléatoire, pas d'horloge)

#v(0.5em)
#grid(
  columns: (1fr, 1fr),
  column-gutter: 1.5em,
  [
    #align(center)[*Pure* #text(fill: rgb("#1a7f37"))[✔]]
    #tbox[
      #mono(size: 0.8em)[double(4) → 8] \
      #mono(size: 0.8em)[double(4) → 8] \
      #mono(size: 0.8em)[double(4) → 8]
    ]
    #v(0.2em)
    #text(size: 0.7em)[Toujours le même résultat]
  ],
  [
    #align(center)[*Pas pure* #text(fill: rgb("#cf222e"))[✘]]
    #tbox[
      #mono(size: 0.8em)[maintenant() → 12:03] \
      #mono(size: 0.8em)[maintenant() → 12:04] \
      #mono(size: 0.8em)[aleatoire() → 0.42]
    ]
    #v(0.2em)
    #text(size: 0.7em)[Dépend de l'extérieur]
  ],
)

== 2.3 - C'est quoi une fonction de hash ?

#let hash-box(body) = box(fill: white, stroke: 2pt + black, inset: 0.5em, radius: 2pt, body)

#align(center)[
  #grid(
    columns: (auto, auto, auto),
    column-gutter: 1em,
    align: horizon + center,
    stack(spacing: 0.4em, hash-box[`a`], hash-box[`password`], hash-box[`un très long texte…`]),
    box(fill: dy-yellow, stroke: 3pt + black, inset: 0.8em, text(weight: "black")[HASH]),
    stack(spacing: 0.4em, hash-box[`0cc175b9…`], hash-box[`5f4dcc3b…`], hash-box[`b3e5a2f1…`]),
  )
]

- Une fonction *pure*, à sens unique : on ne retrouve pas l'entrée depuis l'empreinte
- Entrée de taille quelconque → empreinte de *taille fixe*
- Un petit changement en entrée change tout en sortie

```
hash("password") = 5f4dcc3b5aa765d61d8327deb882cf99
hash("Password") = dc647eb65e6711e155375218212b3964
```

#speaker-note[
  Une fonction de hash, c'est une fonction pure à sens unique, et c'est ce qu'on veut ici. Un simple changement en entrée peut tout changer en sortie.

  Important : contrairement au chiffrement (2.1), il n'existe *aucune fonction inverse* pour retrouver l'entrée depuis l'empreinte — ni avec une clé, ni autrement. C'est voulu : on ne veut jamais pouvoir reconstituer le mot de passe, seulement vérifier qu'une entrée donnée correspond à l'empreinte stockée.
]

== 2.4 - Hashing : MD5

- Lecture en clair impossible, mais attaque par *brute force* possible
- *Problème* : les *collisions* (deux entrées différentes, même hash)

#let ma = "d131dd02c5e6eec4693d9a0698aff95c2fcab58712467eab4004583eb8fb7f8955ad340609f4b30283e488832571415a085125e8f7cdc99fd91dbdf280373c5bd8823e3156348f5bae6dacd436c919c6dd53e2b487da03fd02396306d248cda0e99f33420f577ee8ce54b67080a80d1ec69821bcb6a8839396f9652b6ff72a70"
#let mb = "d131dd02c5e6eec4693d9a0698aff95c2fcab50712467eab4004583eb8fb7f8955ad340609f4b30283e4888325f1415a085125e8f7cdc99fd91dbd7280373c5bd8823e3156348f5bae6dacd436c919c6dd53e23487da03fd02396306d248cda0e99f33420f577ee8ce54b67080280d1ec69821bcb6a8839396f965ab6ff72a70"
#let chunks(s) = range(0, s.len(), step: 64).map(i => s.slice(i, i + 64))

#v(0.3em)
#grid(
  columns: (1fr, 1fr),
  column-gutter: 0.8em,
  ..(("Message A", ma, mb), ("Message B", mb, ma)).map(((name, x, y)) => {
    let xs = chunks(x)
    let ys = chunks(y)
    tbox[
      #text(size: 0.6em, weight: "bold")[#name (128 octets)] \
      #for (i, l) in xs.enumerate() {
        mono(size: 7.6pt, diff-hex(l, ys.at(i)))
        linebreak()
      }
    ]
  }),
)

#align(center)[
  #text(size: 0.75em)[MD5 des deux messages : #mono(size: 1em)[79054025255fb1a26e4bc422aef54eb4]]
]

#v(1fr)
#text(size: 12pt)[Source : Wikipedia, #link("https://en.wikipedia.org/wiki/MD5#Collision_vulnerabilities")[_MD5 : Collision vulnerabilities_] (octets différents surlignés)]

#speaker-note[
  MD5 sert à donner une empreinte unique à un fichier, mais on sait aujourd'hui fabriquer deux fichiers différents avec la même empreinte. Un système qui se fie à cette empreinte peut alors être trompé.

  Imaginez un notaire qui ne lit pas le contrat entier : il vérifie seulement un code imprimé en bas de page. Un fraudeur prépare deux contrats qui ont le même code, un honnête et un piégé. Il fait signer le contrat honnête, puis présente le contrat piégé. Le code est identique, donc tout semble valide. Avec MD5, ce code peut être falsifié de cette façon.

  C'est arrivé en 2012 : le logiciel espion Flame a utilisé cette technique pour se faire passer pour une mise à jour officielle de Microsoft.
]

== 2.5 - Les outils : hashcat et John the Ripper

#grid(
  columns: (1fr, 1fr),
  column-gutter: 1.5em,
  [
    *hashcat*
    #set text(size: 0.8em)
    - Casseur de hash « le plus rapide du monde »
    - Exploite le *GPU* (milliards d'essais par seconde)
    - Modes : dictionnaire (`-a 0`), règles de mutation (`-r`), force brute (`-a 3`)
    - On choisit l'algo avec `-m` (ex : `-m 0` = MD5)
  ],
  [
    *John the Ripper*
    #set text(size: 0.8em)
    - Le classique, né en 1996, historiquement orienté *CPU*
    - Détecte souvent seul le format du hash
    - Modes : dictionnaire (`--wordlist`), règles (`--rules`), incrémental
    - Très pratique pour les fichiers (zip, ssh, etc.) via `*2john`
  ],
)

#v(0.4em)
#align(center)[
  #mono(size: 0.8em)[hashcat -m 0 -a 0 md5.hash example.dict]
]

#v(1fr)
#text(size: 14pt)[Sites : #link("https://hashcat.net/hashcat/")[hashcat.net], #link("https://www.openwall.com/john/")[openwall.com/john]]

== 2.6 - Attaque : force brute

- Teste *toutes* les combinaisons possibles d'un alphabet donné (minuscules, chiffres...), jusqu'à trouver le mot de passe
- Garantie de réussite, mais le temps explose avec la taille de l'alphabet et surtout la longueur (détails : 2.16)
- Hashcat : attaque par masque (`-a 3`), avec incrémentation de la longueur testée

#v(0.4em)
#align(center)[
  #mono(size: 0.8em)[`hashcat -m 0 -a 3 -1 ?l?d --increment md5.hash ?1?1?1?1?1?1?1?1`]
]

#v(1fr)
#text(size: 14pt)[`?1` = jeu de caractères personnalisé n°1, ici `?l?d` (minuscules + chiffres) ; `?1?1?1?1?1?1?1?1` = masque de 8 caractères de ce jeu.]

#speaker-note[
  La démo MD5 qui suit lance les deux attaques : `just crack` (dictionnaire, `example.dict`) puis `just bruteforce` (masque minuscules+chiffres, longueur 1 à 8). Chiffres précis de la démo en 2.21 (Récap).
]

== Démo : MD5

Démo live (`01-md5/`) : hash d'une liste de mots de passe, puis cassage avec hashcat.

#speaker-note[
  Avant de lancer la démo, montrer le fichier de mots de passe initial (`../passwords.txt`) ainsi que les scripts (`hash-command.sh`, `crack-hashes.sh`, `bruteforce-crack.sh`) pour que l'audience comprenne ce qui va être exécuté.
]

== 2.7 - SHA-256 / SHA-512

- Plus robuste face aux collisions
- Mais *trop rapide* : un GPU en teste des milliards par seconde

#v(0.5em)
#let hline(name, h) = (mono(size: 0.75em, name), mono(size: 0.62em, h))
#table(
  columns: (auto, 1fr),
  inset: 0.4em,
  stroke: 1.5pt + black,
  fill: (_, y) => if y == 0 { dy-yellow } else { white },
  [Algo], [Hash de `password`],
  ..hline("MD5", "5f4dcc3b5aa765d61d8327deb882cf99"),
  ..hline("SHA-256", "5e884898da28047151d0e56f8dc6292773603d0d6aabbdd62a11ef721d1542d8"),
  ..hline("SHA-512", "b109f3bbbc244eb82441917ed06d618b9008dd09b3befd1b5e07394c706a8bb9…"),
)

== 2.8 - MD5 et SHA : à quoi ça sert alors ?

- Ils sont faits pour être *rapides* : parfait pour le reste, mauvais pour les mots de passe
- *Intégrité* : vérifier qu'un fichier n'a pas été modifié ou corrompu (checksum d'un téléchargement)
- *Identifiants de contenu* : Git identifie commits et fichiers par leur hash
- *Signatures et certificats* : on signe le hash d'un document plutôt que le document entier
- *Déduplication et caches* : deux contenus identiques ont le même hash
- *Structures de données* (`HashMap`, `dict`, `Set`) : le hash de la clé donne l'emplacement en mémoire. Rien à voir avec nos tables de mots de passe

#v(0.3em)
#align(center)[
  #mono(size: 0.8em)[sha256sum debian.iso → comparer avec le hash publié]
]

#speaker-note[
  Signatures et certificats : permet de vérifier la mise à jour d'un logiciel à partir de son contenu, du checksum signé et du certificat qu'on a sur le PC.

  Déduplication et caches : analogie avec la messagerie type Discord. Une image envoyée par A, puis la même image renvoyée par B : la première fois elle est téléchargée, la seconde non, elle est dédupliquée.

  Structures de données : optimisation de l'accès à la donnée.
]

== Démo : SHA-512

Démo live (`02-sha512/`).

== 2.9 - Hash lent

- *PBKDF2* (ex : PBKDF2-HMAC-SHA512) : on répète le hash des centaines de milliers de fois
- Le coût est réglable (nombre d'itérations)
- Le sel est optionnel ici : on y reviendra un peu plus tard

#v(0.4em)
#align(center)[
  #tbox(fill: white)[
    #mono(size: 0.9em)[PBKDF2-HMAC-SHA512(mot de passe, 220 000 itérations)]
  ]
]

#speaker-note[
  On répète le hash, mais chaque itération utilise le hash de la précédente. Par convention (donnée par l'OWASP), on utilise 220 000 itérations pour SHA-512. L'OWASP recommande 600 000 pour SHA-256.
]

== 2.10 - Combien de hashs par seconde ?

- Mesures hashcat sur *un seul GPU grand public* (RTX 4090), par algorithme :

#v(0.3em)
#align(center)[
  #table(
    columns: (auto, auto),
    inset: 0.35em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [Algorithme], [Essais par seconde],
    [MD5], [164,1 milliards],
    [SHA-256], [22,0 milliards],
    [SHA-512], [7,5 milliards],
    [PBKDF2-SHA512 (220 000 it.)], [≈ 14 000],
    [bcrypt (coût 10)], [≈ 5 750],
    [Argon2id], [non mesuré (mémoire élevée : GPU peu efficace)],
  )
]

#v(0.2em)
#text(size: 0.65em)[PBKDF2 : mesuré à 999 itérations (3,1 M/s), ramené à 220 000 itérations (÷ 220). bcrypt : mesuré au coût 5 (184 kH/s), ramené au coût 10 recommandé OWASP (÷ 32, un coût de plus double le travail). Plus c'est lent pour l'attaquant, mieux c'est.]

#v(1fr)
#text(size: 14pt)[Source : #link("https://gist.github.com/Chick3nman/32e662a5bb63bc4f51b847bb422222fd")[benchmark hashcat v6.2.6, RTX 4090]]

== Démo : PBKDF2

Démo live (`03-pbkdf2/`) : hash avec 220 000 itérations, puis cassage avec hashcat (beaucoup plus lent qu'un MD5/SHA-512).

== 2.11 - Attaque : les rainbow tables

- Tables pré-calculées hash → mot de passe : on cherche le hash volé dans la table
- Rappel : un hash est une *fonction pure* → un même mot de passe donne *toujours* le même hash, donc on peut le pré-calculer une fois pour toutes

#v(0.3em)
#align(center)[
  #db-table(
    [Hash (MD5)], [Mot de passe],
    mono[e10adc3949ba59abbe56e057f20f883e], mono[123456],
    mono[5f4dcc3b5aa765d61d8327deb882cf99], mono[password],
    mono[d8578edf8458ce06fbc5bb76a58c5ca4], mono[qwerty],
    mono[ab4f63f9ac65152575886860dde480a1], mono[azerty],
    mono[0d107d09f5bbe40cade3de5c71e9e9b7], mono[letmein],
  )
]

#v(1fr)
#text(size: 14pt)[Extrait simplifié (une vraie rainbow table stocke des chaînes de hash). Exemple de vraies tables : #link("https://freerainbowtables.com/")[freerainbowtables.com]]

#speaker-note[
  Pour aller plus loin : #link("https://crackstation.net/hashing-security.htm")[crackstation.net/hashing-security.htm]
]

== 2.12 - Sel

- Valeur aléatoire *unique par utilisateur*, qu'on *colle au mot de passe* (concaténation) avant de hasher : hash(sel + mot de passe)
- Rend les rainbow tables inutilisables
- Stocké à côté du hash

#v(0.3em)
#align(center)[
  #table(
    columns: 4,
    inset: 0.4em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [login], [mot de passe], [sel], [hash (SHA-512, tronqué)],
    mono[alice], mono[password], mono[k9X2], mono[f9f58b8bbbf04c76…],
    mono[bob], mono[password], mono[Zp4q], mono[b347b2552f9dde33…],
  )

  #text(size: 0.75em)[Même mot de passe, hashs différents]
]

#speaker-note[
  Le sel doit être unique par utilisateur, ce qui rend les rainbow tables obsolètes. Un même mot de passe aura donc un hash différent grâce à ce nouveau paramètre.
]

== 2.13 - Attaque : dictionnaire et mutations

- Le sel bloque les rainbow tables, mais pas un attaquant qui *teste des mots de passe probables*
- *Dictionnaire* : liste de mots de passe courants (issus de fuites, mots usuels)
- *Dictionnaire + mutations* : règles de transformation appliquées à chaque mot

#v(0.3em)
#align(center)[
  #db-table(
    [Dictionnaire], [Mutations testées],
    mono[password], mono[P\@ssw0rd · password1 · Password!],
    mono[soleil], mono[S0leil · soleil2024 · Soleil!],
  )

  #text(size: 0.75em)[hashcat : #mono(size: 1em)[-a 0] (dictionnaire), #mono(size: 1em)[-r] (règles de mutation)]
]

== Démo : sel

Démo live (`04-salt/`) : mêmes mots de passe, sel aléatoire différent à chaque fois, donc hashs tous différents malgré le même algorithme utilisé (PBKDF2-HMAC-SHA512, 220 000 itérations, cf. 2.9). Dictionnaire (mode 12100) : retrouve la plupart, sauf gina, absente du dictionnaire.

#v(0.2em)
#align(center)[
  #table(
    columns: 4,
    inset: 0.3em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [login], [mot de passe], [sel], [PBKDF2-HMAC-SHA512, tronqué],
    mono(size: 0.6em)[alice], mono(size: 0.6em)[password], mono(size: 0.6em)[904256db96742fb4], mono(size: 0.6em)[Sm39bSTHYhiT7OJmGTOhbA…],
    mono(size: 0.6em)[bob], mono(size: 0.6em)[password], mono(size: 0.6em)[69ff52c14f2cfbe9], mono(size: 0.6em)[oUj/lFDlw2FwF9f/oGVXCd…],
    mono(size: 0.6em)[carol], mono(size: 0.6em)[password], mono(size: 0.6em)[821df4cfcf3d715d], mono(size: 0.6em)[QdLiyupKxYHOdll3vE9Nzf…],
    mono(size: 0.6em)[dave], mono(size: 0.6em)[letmein], mono(size: 0.6em)[d2f86d204d0e3859], mono(size: 0.6em)[lQhifqW6nPv1xbCC7YDgy6…],
    mono(size: 0.6em)[erin], mono(size: 0.6em)[letmein], mono(size: 0.6em)[e4441351008d9dec], mono(size: 0.6em)[l8LIwftNtSQr+rSTtkt0y1…],
    mono(size: 0.6em)[gina], mono(size: 0.6em)[finistdevs29], mono(size: 0.6em)[61916ecab0c27aed], mono(size: 0.6em)[bBFdHiVwqCqOOEBu1Adl/h…],
  )
]

#speaker-note[
  Lancer `just hash` dans `04-salt/` (sel tiré avec `openssl rand`), puis `just crack`. Sans sel, les 3 « password » auraient eu le même hash. Plus lent à casser que la démo SHA-512 (~2 min pour 7 hashs au lieu d'instantané), à cause de PBKDF2 : le sel et le hash lent se cumulent, mais aucun des deux seul n'aurait suffi. gina (finistdevs29) reste non cassée : voir la démo de règles de mutation plus loin.
]

== 2.14 - Règles de mutation hashcat

- hashcat applique des *règles* (ex. *best64.rule*, fourni avec hashcat) : une ligne = une suite d'opérations appliquée à chaque mot du dictionnaire

#v(0.3em)
#align(center)[
  #table(
    columns: 3,
    inset: 0.4em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [mot de passe], [règle hashcat], [résultat],
    mono[soleil], mono[c], mono[Soleil],
    mono[soleil], mono[c so0], mono[S0leil],
    mono[soleil], mono[\$2 \$0 \$2 \$4], mono[soleil2024],
    mono[soleil], mono[c \$!], mono[Soleil!],
    mono[password], mono[\$1], mono[password1],
    mono[password], mono[c sa\@ so0], mono[P\@ssw0rd],
  )
]

#text(size: 14pt)[Mutations de la slide précédente, obtenues avec #mono(size: 1em)[c] (capitalise), #mono(size: 1em)[so0]/#mono(size: 1em)[sa\@] (substitution « leet »), #mono(size: 1em)[\$x] (ajoute x). Source : #link("https://github.com/hashcat/hashcat/blob/v6.2.6/rules/best64.rule")[best64.rule, dépôt hashcat] — installé par le paquet `hashcat` (`/usr/share/hashcat/rules/best64.rule`)]

#speaker-note[
  hashcat : #mono(size: 1em)[-r /usr/share/hashcat/rules/best64.rule]. D'autres fichiers sont fournis : generated.rule (plus exhaustif, plus lent), rockyou-30000.rule (entraîné sur la fuite RockYou).
]

== Démo : règles de mutation

Démo live (`04-salt/`, #mono(size: 1em)[just mutation]) : `gina` (`finistdevs29`, slide précédente) a résisté au dictionnaire seul. `finistdevs29` = le mot `finistdevs` (nouveau dictionnaire dédié) + un suffixe `29` prévisible.

#v(0.3em)
#align(center)[
  #table(
    columns: 2,
    inset: 0.4em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [règles essayées], [résultat],
    mono[best64.rule (2.8)], [✗ pas de règle #mono(size: 1em)[\$2 \$9]],
    mono[rockyou-30000.rule], [✓ cassé (ligne 71 : #mono(size: 1em)[\$2 \$9])],
  )
]

#text(size: 14pt)[Un dictionnaire plus exhaustif, ou simplement une liste de règles différente, suffit là où la précédente échouait : le choix du jeu de règles compte autant que celui du dictionnaire.]

#speaker-note[
  `finistdevs29` résiste au brute-force (12 car., hors du masque de 01-md5/bruteforce-crack.sh) et à un dictionnaire pur (absent d'example.dict), même salé + PBKDF2. Avec #mono(size: 1em)[-d 1 -S] (petit dictionnaire + grosse liste de règles, cf. le conseil de hashcat lui-même) : ~3-4 min au total pour les deux tentatives (`../custom.dict` contient aussi `finist`, réutilisé par `06-bcrypt/mutation-crack.sh`, ce qui double le nombre de candidats testés ici sans rien changer au résultat : seule gina est cassée).
]

== 2.15 - Les mots de passe les plus courants

- Un dictionnaire n'est pas théorique : les mots de passe réels sont *très prévisibles*
- Top 10 mondial 2025 (NordPass ; la liste SecLists 2025 est quasi identique) :

#v(0.3em)
#align(center)[
  #table(
    columns: 5,
    inset: 0.4em,
    stroke: 1.5pt + black,
    fill: white,
    align: left,
    mono[1. 123456], mono[2. admin], mono[3. 12345678], mono[4. 123456789], mono[5. 12345],
    mono[6. password], mono[7. Aa123455], mono[8. 1234567890], mono[9. pass\@123], mono[10. admin123],
  )
]

#v(0.3em)
- Ils tombent tous dans les *premières secondes* d'une attaque par dictionnaire
- Même constat sur la liste *RockYou* (fuite de 2009) : `123456`, `12345`, `password`…

#v(1fr)
#text(size: 12pt)[Sources : NordPass 2025 (via #link("https://devolutions.net/blog/most-common-passwords-of-2025-the-more-things-change-the-more-they-stay-the-same/")[Devolutions]) ; #link("https://github.com/danielmiessler/SecLists/blob/master/Passwords/Common-Credentials/2025-199_most_used_passwords.txt")[SecLists, 2025-199_most_used_passwords] ; RockYou : #link("https://en.wikipedia.org/wiki/RockYou")[Wikipedia] (fuite de décembre 2009, plus de 32 M de comptes) et #link("https://md5hashonline.com/most-common-passwords/")[md5hashonline.com] (classement)]

== 2.16 - Force brute et entropie

- Sans dictionnaire : on teste *toutes* les combinaisons. Le temps dépend de l'*alphabet* et surtout de la *longueur*
- Chaque caractère de plus multiplie le temps par la taille de l'alphabet

#v(0.3em)
#align(center)[
  #set text(size: 0.8em)
  #table(
    columns: 4,
    inset: 0.35em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [Mot de passe], [MD5], [PBKDF2-SHA512 (220 000 it.)], [bcrypt (coût 10)],
    [8 minuscules], [≈ 1,3 seconde], [≈ 170 jours], [≈ 420 jours],
    [8 caractères imprimables], [≈ 11 heures], [≈ 15 000 ans], [≈ 36 500 ans],
    [12 caractères imprimables], [≈ 104 000 ans], [≈ 1 200 milliards d'années], [≈ 2 980 milliards d'années],
  )
]

#v(0.2em)
#text(size: 0.7em)[Calcul : nombre de combinaisons ÷ vitesse d'une RTX 4090 (MD5 : 164 GH/s, PBKDF2-SHA512 : ≈ 14 000 essais/s, bcrypt coût 10 : ≈ 5 750 essais/s, déduit du coût 5 mesuré ÷ 32).]

#v(1fr)
#text(size: 14pt)[Vitesses : #link("https://gist.github.com/Chick3nman/32e662a5bb63bc4f51b847bb422222fd")[benchmark hashcat v6.2.6 sur RTX 4090]]

== 2.17 - Longueur plutôt que complexité

#align(center)[
  #move(dy: -24pt, image("rsc/xkcd-936-password-strength.png", height: 370pt))
]

#place(bottom + left, dy: 8pt, text(size: 12pt)[Source : #link("https://xkcd.com/936/")[xkcd 936, _Password Strength_] \ Randall Munroe, CC BY-NC 2.5])

#speaker-note[
  Une phrase de passe de plusieurs mots aléatoires est plus facile à retenir et plus longue qu'un mot court avec des substitutions (P\@ssw0rd), donc plus résistante à la force brute.
]

== 2.18 - Poivre

- Secret *commun* à tous les utilisateurs, *jamais stocké avec la BDD*
- Comme le sel, il est ajouté au mot de passe avant le hash, mais *il reste secret*
- Une fuite de la seule BDD (injection SQL, sauvegarde) ne suffit plus à casser les hashs : sans le poivre, impossible de tester des mots de passe

#v(0.3em)
#align(center)[
  #grid(
    columns: (auto, auto, auto),
    column-gutter: 1.2em,
    align: horizon + center,
    tbox[
      #text(size: 0.6em, weight: "bold")[Base de données] \
      #mono[hash + sel]
    ],
    text(size: 1.2em, weight: "black")[≠],
    tbox(fill: dy-yellow)[
      #text(size: 0.6em, weight: "bold")[Ailleurs (coffre, HSM…)] \
      #mono[poivre]
    ],
  )

  #v(0.4em)
  #mono(size: 0.8em)[hash(mot de passe + sel + poivre)]
]

== 2.19 - HMAC

- *HMAC(clé, message)* : un hash qui mélange le message avec une *clé secrète*
- Même clé + même message → même résultat (fonction pure), mais sans la clé, impossible de le recalculer
- C'est la brique de *PBKDF2* (qui répète un HMAC des milliers de fois) et l'outil du *poivre*

#v(0.3em)
#align(center)[
  #grid(
    columns: (auto, auto, auto),
    column-gutter: 0.8em,
    align: horizon + center,
    box(stroke: 3pt + black, inset: 0.6em, text(weight: "black")[HMAC(#mono[message] + #mono[clé secrète])]),
    arrow,
    tbox(fill: dy-yellow)[#mono[hash]],
  )

  #v(0.3em)
  #mono(size: 0.7em)[HMAC-SHA256("alice", clé) = 9c1f…]
]

== 2.20 - Poivre : quelle stratégie ?

#[
  #set text(size: 0.76em)
  Deux façons d'utiliser le poivre (OWASP), avec PBKDF2-HMAC-SHA512 en exemple :

  #v(0.3em)
  #let flow(label, ..steps) = {
    stack(
      dir: ttb,
      spacing: 0.2em,
      text(weight: "bold", size: 1.1em)[#label],
      {
        let items = ()
        for (i, s) in steps.pos().enumerate() {
          if i > 0 { items.push(arrow) }
          items.push(s)
        }
        stack(dir: ltr, spacing: 0.35em, ..items.map(x => box(x)))
      },
    )
  }
  #flow([Avant], tbox[mot de passe + *poivre*], tbox[PBKDF2-HMAC-SHA512], tbox(fill: dy-yellow)[hash stocké])
  #v(0.4em)
  #flow([Après], tbox[mot de passe], tbox[PBKDF2-HMAC-SHA512], tbox[HMAC-SHA512(*poivre*, hash)], tbox(fill: dy-yellow)[hash stocké])
  #v(0.3em)
  - *Avant* : le poivre est collé au mot de passe, comme un sel secret
  - *Après* : on hache normalement, puis on « signe » le hash avec un HMAC (vu juste avant) dont la clé est le poivre
  - À la connexion, on refait exactement le même calcul et on compare
  - NIST et OWASP : plutôt *après* ; ParagonIE : *chiffrer* le hash avec une clé
  - Changer de poivre impose un reset des mots de passe (ou garder l'ancien et stocker une *version* à côté du hash)
]

#v(1fr)
#text(size: 14pt)[Sources : #link("https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html")[OWASP] (Peppering), #link("https://pages.nist.gov/800-63-4/sp800-63b.html")[NIST SP 800-63B-4], #link("https://paragonie.com/blog/2016/02/how-safely-store-password-in-2016")[ParagonIE]]

#speaker-note[
  *Avant ou après ?* Les deux sont sûrs s'ils sont bien implémentés, mais pas équivalents (raisonnement personnel, à partir d'OWASP et NIST, aucune source ne démontre qu'un est plus fort).

  *Après (HMAC du hash), préféré* : le poivre est une clé, ce qui est le rôle du HMAC (NIST : « keyed hash or encryption » avec une clé secrète). On ajoute une couche sans toucher à l'algo de hash lent. On peut l'appliquer à une BDD existante sans connaître les mots de passe : `HMAC(poivre, hash_existant)`, utile en migration. Rotation à la connexion avec une version du poivre stockée. Seul compatible avec un HSM/KMS : la clé ne sort pas, on lui envoie le hash et il calcule le HMAC.

  *Avant (poivre collé au mot de passe)* : impossible à ajouter sur l'existant (il faut attendre que chaque utilisateur se reconnecte). Dépend de la gestion des entrées de l'algo (ex : bcrypt tronque à 72 octets, un poivre ajouté après le mot de passe peut être coupé). Plus simple à coder.

  *Argon2* (RFC 9106, §3.1) a un paramètre optionnel *K, « secret value »* en plus du sel : il entre dans le calcul de l'état initial avec le mot de passe, le sel et les paramètres. C'est un poivre natif, « avant » mais proprement séparé du mot de passe (pas de troncature ni de concaténation ambiguë). Il existe aussi X (associated data, non secret). À vérifier : les libs courantes (argon2-cffi, Spring Security, libsodium) n'exposent pas toujours K.

  *HSM ou Argon2id, que favoriser ?* Ce n'est pas un choix exclusif : ils agissent à deux niveaux. Argon2id est le *hash du mot de passe* (indispensable, recommandé par OWASP). Le HSM protège la *clé du poivre* (défense en profondeur, optionnelle). On les combine : Argon2id d'abord, puis HMAC calculé par le HSM sur le hash (stratégie « après »). Le paramètre K d'Argon2 n'a de sens que sans HSM : un vrai HSM ne laisse jamais sortir sa clé en clair, donc K suppose que le poivre vive dans un secret manager logiciel, pas dans un HSM. Ordre de priorité : 1) hash lent bien paramétré (Argon2id), 2) poivre « après » via HMAC, clé en HSM/KMS si disponible, sinon secret manager.

  La rotation « directe » du chiffrement du hash (ParagonIE) est ma déduction : on déchiffre avec l'ancienne clé et on rechiffre avec la nouvelle, sans connaître le mot de passe. À valider avant de l'affirmer.
]

== Démo : poivre

#text(size: 0.85em)[Démo live (`05-pepper/`) : mêmes utilisateurs/mots de passe que `04-salt/`, mais le poivre est concaténé #emph[avant] le mot de passe : #mono(size: 1em)[PBKDF2(mdp + poivre, sel)]. `pepper.secret` n'est *jamais* dans `hashes.txt`.]

#align(center)[
  #table(
    columns: 4,
    inset: 0.15em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [login], [mot de passe], [sel], [hash, tronqué],
    mono(size: 0.5em)[alice], mono(size: 0.5em)[password], mono(size: 0.5em)[Ppuj8dZkFmk=], mono(size: 0.5em)[LnXh6iITzX5E57kMB3M2…],
    mono(size: 0.5em)[bob], mono(size: 0.5em)[password], mono(size: 0.5em)[hSXQeg4X\/\/hs=], mono(size: 0.5em)[QQ1FBBqO531GG7ZYRH+z…],
    mono(size: 0.5em)[carol], mono(size: 0.5em)[password], mono(size: 0.5em)[M7lxejpdMPM=], mono(size: 0.5em)[PUz\/\/NdC3f73mA5CSMeB…],
    mono(size: 0.5em)[dave], mono(size: 0.5em)[letmein], mono(size: 0.5em)[ZQJz0iwKwgY=], mono(size: 0.5em)[XBQCKy85p7MxnR6Dhjm…],
    mono(size: 0.5em)[erin], mono(size: 0.5em)[letmein], mono(size: 0.5em)[07wmcQmkN2Y=], mono(size: 0.5em)[CxfT0pwc40bNqDSKurIU…],
    mono(size: 0.5em)[frank], mono(size: 0.5em)[qwerty], mono(size: 0.5em)[wH\/\/mYvJk0aM=], mono(size: 0.5em)[d+7CCnIbMNf2+m49dsn9…],
  )
]

#v(0.15em)
#text(size: 0.85em)[
  - #mono(size: 1em)[just crack] (dictionnaire, *sans* poivre) : ✗ 0/6 — cryptographiquement impossible
  - #mono(size: 1em)[just crack-with-pepper] (poivre volé *aussi*) : ✓ 6/6 en~2 min (hashcat, même dictionnaire que les autres démos)
]

#v(1fr)
#text(size: 10pt, style: "italic")[Note : « avant » utilisé ici (pas « après », pourtant recommandé, cf. 2.20) car hashcat n'a aucun mode pour attaquer nativement un hash signé par un HMAC externe.]

#speaker-note[
  `just hash` puis `just crack` : 0/6, même durée que l'attaque sans poivre (~2 min, tout le dictionnaire est quand même essayé). hashcat n'a aucun mode pour « PBKDF2 puis HMAC avec une clé externe », donc stratégie "après" impossible à rejouer nativement avec l'outil ; cette démo utilise donc "avant" (poivre concaténé au mot de passe) pour rester 100% hashcat, à pleine vitesse GPU, avec `example.dict` en entier : `just crack-with-pepper` ajoute juste le poivre à la fin de chaque mot du dictionnaire avant de relancer `-m 12100`. En prod, "après" (HMAC du hash) reste recommandé OWASP/NIST (cf. 2.20) : il évite qu'un poivre utilisable "avant" permette d'allonger artificiellement un mot de passe faible. Le message clé reste le même : le poivre protège contre une fuite de la seule BDD, pas contre la fuite des deux secrets à la fois — d'où l'intérêt de le stocker ailleurs (HSM/coffre, cf. 2.22).
]

== 2.21 - Récap : les démos en chiffres

#text(size: 0.8em)[Même machine pour toutes les mesures : GPU NVIDIA RTX 4080, hashcat, dictionnaire #mono(size: 1em)[example.dict] (128 416 mots).]

#v(0.3em)
#align(center)[
  #set text(size: 0.52em)
  #table(
    columns: (auto, 1fr, auto, auto, auto),
    inset: 0.35em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [Démo], [Attaque], [Cassés], [Durée], [Vitesse hashcat],
    [01 — MD5], [Dictionnaire], [12/15], [~8 s], [keyspace trop petit pour la vraie vitesse GPU],
    [], [Brute force (masque, 8 car.)], [13/15], [~1 min], [61,8 GH/s],
    [02 — SHA-512], [Dictionnaire], [12/15], [~2 s], [~34 MH/s],
    [], [Brute force (masque, 8 car.)], [13/15], [~12 min], [4,26 GH/s],
    [03 — PBKDF2], [Dictionnaire (220 000 itér.)], [12/15], [~29 s], [~5,7 kH/s],
    [], [Brute force (masque, 4 car.)], [0/15], [~9 min 45], [keyspace trop petit pour la vraie vitesse GPU],
    [04 — Sel], [Dictionnaire], [6/7], [~2 min], [~7,3 kH/s],
    [], [Mutation (#mono(size: 1em)[best64] + #mono(size: 1em)[rockyou-30000])], [+1/7], [~3 min 40], [~2,0 kH/s],
    [05 — Poivre], [Dictionnaire (sans poivre)], [0/6], [~1 min 54], [~7,7 kH/s],
    [], [Dictionnaire (poivre volé aussi)], [6/6], [~1 min 30], [~7,7 kH/s],
    [06 — bcrypt], [Dictionnaire (coût 10)], [12/15], [~4 min 43], [~5,1 kH/s],
    [], [Mutation (#mono(size: 1em)[best64] + #mono(size: 1em)[rockyou-30000])], [+3/15], [~3 min], [~4,9 kH/s],
  )
]

#v(1fr)
#text(size: 10pt, style: "italic")[bcrypt (06) n'est pas rejoué en live pendant le talk, mais les chiffres sont réels (même machine, mêmes conditions) pour pouvoir en parler.]

#speaker-note[
  Mesures faites une seule fois (pas de moyenne sur plusieurs runs), à titre d'ordre de grandeur pour la présentation — pas des benchmarks rigoureux. « Cassés » = nombre de mots de passe retrouvés sur le total de la démo ; le `+` pour les attaques par mutation indique les mots de passe cassés *en plus* de l'attaque par dictionnaire qui précède (potfile hashcat partagé entre les deux étapes d'une même démo).

  Points à souligner si questions : le sel (04) ne ralentit pas le calcul par hash, mais empêche de partager le travail entre hashes identiques (d'où un `Recovered` qui grimpe lentement avec le nombre de comptes) ; bcrypt (06) a le même effet pour une raison différente (salt intégré au hash, cf. slide dédiée) *en plus* d'être un algo volontairement lent, ce qui cumule les deux effets et explique le ~4 min 43 pour seulement 15 hashs contre ~2 min pour 7 en PBKDF2 salé. Le poivre (05) ne change pas la vitesse hashcat : sans le secret c'est juste impossible (0/6, pas plus lent), avec le secret volé c'est aussi rapide qu'un dictionnaire normal.

  Brute force 02 vs 03 : même masque minuscules+chiffres, mais le nombre de caractères diffère (8 pour SHA-512, 4 seulement pour PBKDF2) à cause des 220 000 itérations — ~500 000x plus lent par candidat (≈8,4 kH/s mesurés sur le masque pur PBKDF2, contre des GH/s en SHA-512). Le même masque 1-8 caractères qu'en 02 prendrait des années ici ; même un masque 5 caractères prendrait ~2h pour ne récupérer que `admin`. Limiter à 4 caractères garde une démo live de quelques minutes, au prix de 0/15 cassé (le mot de passe le plus court, `admin`, fait 5 caractères) — ce qui illustre justement le propos : un algorithme lent rend le brute-force impraticable même sur un espace de recherche minuscule.

  Anecdote sympa sur la mutation bcrypt (06) : `finist29` et `finistdevs29` sont les cibles voulues (règle `$2 $9` de `rockyou-30000.rule`), mais la même règle casse *aussi* `finistdev` en bonus — une autre règle de ce même fichier supprime juste le dernier caractère de `finistdevs`, donnant `finistdev` par accident. Ça illustre bien qu'une règle de mutation peut raccourcir un mot du dictionnaire, pas seulement l'allonger : on ne sait jamais à l'avance tout ce qu'une liste de règles va réussir à casser.
]

== 2.22 - Poivre : où le stocker ?

- Secret *commun*, jamais stocké avec la BDD
- Où le stocker ? *Du plus au moins recommandé* :

#v(0.2em)
#align(center)[
  #set text(size: 0.72em)
  #table(
    columns: (auto, auto, 1fr),
    inset: 0.35em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [\#], [Emplacement], [C'est quoi ?],
    [1], [*HSM* \ (matériel)], [Boîtier physique qui garde la clé : elle n'en sort jamais, on lui envoie des données et il calcule le HMAC],
    [1], [*KMS* \ (cloud)], [Même principe en service managé (AWS KMS, Azure Key Vault, GCP KMS), adossé à des HSM],
    [2], [*Secret manager*], [Coffre logiciel (Vault, AWS Secrets Manager) : l'appli récupère le poivre au démarrage, accès contrôlé et audité],
    [3], [Variable d'environnement], [Injectée au déploiement : lisible par quiconque accède au serveur ou aux dumps],
    [4], [Dans le code], [À éviter : fuite du dépôt = fuite du poivre],
  )
]

#v(1fr)
#text(size: 14pt)[Sources : #link("https://pages.nist.gov/800-63-4/sp800-63b.html")[NIST SP 800-63B-4] (secret « SHOULD » en HSM/TEE), #link("https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html")[OWASP] (vault ou HSM)]

== 2.23 - Le HSM, c'est quoi ?

#[
  #set text(size: 0.62em)
  - *HSM (Hardware Security Module)* : boîtier physique dédié au calcul cryptographique
  - La clé est générée *dans* le matériel et n'en sort *jamais en clair* : on lui envoie une donnée, il renvoie le résultat (HMAC, signature, déchiffrement)
  - Résiste aux intrusions physiques : tentative d'ouverture ou de sonde détectée → clé effacée automatiquement (*tamper-evident / tamper-resistant*)
  - Certifié *FIPS 140-2/3* ou *Critères Communs*, audité par des laboratoires indépendants
  - *KMS* : même principe en service managé cloud (AWS KMS/CloudHSM, Azure Key Vault, GCP Cloud KMS), adossé à des HSM chez le fournisseur
]

#v(0.15em)
#align(center)[
  #grid(
    columns: (auto, auto, auto, auto, auto),
    column-gutter: 0.4em,
    align: horizon + center,
    [
      #image("rsc/icons/1F5A5.svg", height: 1.9em)
      #text(size: 0.45em, weight: "bold")[Appli]
    ],
    arrow,
    box(stroke: 3pt + black, inset: 0.3em, fill: dy-yellow, radius: 2pt)[
      #align(center)[
        #image("rsc/icons/1F510.svg", height: 1.6em)
        #text(weight: "black")[HSM]
        #text(size: 0.4em)[la clé reste \ dedans]
      ]
    ],
    arrow,
    [
      #image("rsc/icons/1F6E1.svg", height: 1.9em)
      #text(size: 0.45em, weight: "bold")[résultat signé]
    ],
  )
  #v(0.1em)
  #mono(size: 0.5em)[requête : HMAC(poivre, hash) → réponse : HMAC calculé (jamais la clé)]
]

#v(1fr)
#text(size: 14pt)[Sources : #link("https://csrc.nist.gov/pubs/fips/140-3/final")[NIST FIPS 140-3], #link("https://cheatsheetseries.owasp.org/cheatsheets/Cryptographic_Storage_Cheat_Sheet.html")[OWASP] (Cryptographic Storage Cheat Sheet, gestion des clés)]

#speaker-note[
  #set text(size: 0.85em)
  Le HSM protège la *clé du poivre*, pas le hash (défense en profondeur, pas un substitut à Argon2id/PBKDF2).

  Il expose nativement des opérations génériques type « calcule un HMAC avec ma clé interne sur cette donnée » (PKCS#11, AWS KMS `GenerateMac`…) — c'est ce qui permet la stratégie HMAC-après (cf. 2.20).

  Coût : HSM physique (Thales Luna, YubiHSM) = investissement + maintenance ; KMS cloud (AWS/Azure/GCP) loue via API. Limite : appel réseau → latence + dépendance de disponibilité.

  Le *TPM* (puce quasi systématique en PC/laptop) protège un seul appareil, et c'est lui que *BitLocker* utilise pour chiffrer le disque. Le HSM vu ici en est la version à l'échelle, pour plusieurs serveurs à la fois.
]

== 2.24 - Les bons exemples

- Suivre l'*OWASP Password Storage Cheat Sheet*
- Ne pas inventer sa propre crypto

#v(0.3em)
#align(center)[
  #table(
    columns: 2,
    inset: 0.4em,
    stroke: 1.5pt + black,
    fill: (_, y) => if y == 0 { dy-yellow } else { white },
    align: left,
    [Algorithme], [Paramètres minimum recommandés],
    [Argon2id], [19 Mio de mémoire, 2 itérations, 1 de parallélisme],
    [scrypt], [N = 2#super[17], r = 8, p = 1],
    [bcrypt], [facteur de coût ≥ 10],
    [PBKDF2-HMAC-SHA256], [600 000 itérations],
  )
]

#v(1fr)
#text(size: 14pt)[Source : OWASP, #link("https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html")[_Password Storage Cheat Sheet_]]

== 2.25 - Pourquoi Argon2id ?

#[
  #set text(size: 0.68em)
  - Vainqueur du *Password Hashing Competition* (2015), standardisé *RFC 9106*
  - *Memory-hard* : chaque essai réserve un bloc de mémoire (configurable, ≥ 19 Mio recommandé OWASP), pas seulement du calcul → un GPU (des milliers de cœurs, peu de mémoire chacun) ne peut plus en paralléliser autant
  - 3 variantes : *Argon2d* (résiste au GPU, vulnérable aux canaux auxiliaires), *Argon2i* (résiste aux canaux auxiliaires), *Argon2id* : hybride des deux, variante *recommandée par défaut* (RFC 9106)
  - Supporte aussi un secret optionnel intégré au calcul (poivre natif, cf. 2.22)
]

#v(0.2em)
#align(center)[
  #let core(w: 0.9em, label: none) = box(width: w, height: 1.1em, fill: dy-yellow, stroke: 1.2pt + black, radius: 2pt, inset: 1pt)[
    #if label != none [#align(center)[#text(size: 0.38em)[#label]]]
  ]
  #text(size: 0.6em)[PBKDF2 / bcrypt : mémoire négligeable par essai → le GPU remplit toute sa mémoire d'essais en parallèle]
  #v(0.05em)
  #stack(dir: ltr, spacing: 0.06em, ..range(18).map(_ => core()))
  #v(0.12em)
  #text(size: 0.6em)[Argon2id : ≥ 19 Mio par essai → seule une poignée tient dans la même mémoire GPU]
  #v(0.05em)
  #stack(dir: ltr, spacing: 0.06em, core(w: 7.5em, label: [19 Mio]), core(w: 7.5em, label: [19 Mio]))
]

#v(1fr)
#text(size: 14pt)[Sources : #link("https://www.rfc-editor.org/rfc/rfc9106.html")[RFC 9106], #link("https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html")[OWASP Password Storage Cheat Sheet] (1#super[er] choix recommandé)]

#speaker-note[
  #set text(size: 0.75em)
  Concours 2013-2015 (inspiré NIST SHA-3/AES) ; RFC 9106 (2021) rend Argon2id *obligatoire à implémenter*. Paramètres : voir le lien OWASP.

  Gérer le poivre avec Argon2id (cf. 2.20-2.23) : *K (secret direct)* demande le poivre en clair dans le process — donc un secret manager logiciel, pas un vrai HSM (clé non exportable par construction). *HMAC après coup (préféré)* — le HSM expose nativement une opération HMAC interne : hash envoyé, HMAC(poivre, hash) renvoyé, clé jamais sortie ; seule approche utilisable avec un vrai HSM (Argon2id n'est pas un primitif HSM).

  Canaux auxiliaires : ce qui peut fuir avec Argon2, c'est _pendant_ le calcul : les adresses d'accès mémoire. Si le schéma d'accès dépend du mot de passe (Argon2d), un attaquant qui partage la machine (cache, VM voisine, enclave) observe quelles lignes de cache sont touchées. Il peut alors tester des candidats en vérifiant s'ils produisent le même schéma, ce qui accélère une attaque par dictionnaire ou réduit l'espace de recherche.

  Schéma : proportions non à l'échelle, juste illustratif.
]

= 3 - Au-delà du hash

== 3.1 - Comparaison en temps constant

- Comparer deux hashs avec `==` s'arrête au *premier octet différent* : le temps de réponse fuit de l'information (*timing attack*)
- Utiliser une comparaison *en temps constant*
- Les libs de hash de mots de passe font déjà la vérification pour vous : ne pas recoder la comparaison

#v(0.3em)
#align(center)[
  #db-table(
    [Langage], [Fonction],
    [Java], mono[MessageDigest.isEqual],
    [Python], mono[hmac.compare_digest],
    [Node.js], mono[crypto.timingSafeEqual],
  )
]

== 3.2 - Migrer d'anciens hashs

- Cas réel : une BDD en MD5 ou SHA-1, qu'on veut faire passer à Argon2id
- On ne peut pas convertir un hash : il faut le mot de passe en clair
- *À la connexion* : vérifier avec l'ancien hash, puis re-hasher avec le nouvel algo et remplacer
- Stocker l'algo et ses paramètres *avec le hash* (format PHC) pour accepter un mélange ancien/nouveau pendant la transition

#v(0.3em)
#align(center)[
  #tbox(fill: white)[
    #mono(size: 0.62em)[\$argon2id\$v=19\$m=19456,t=2,p=1\$\<sel\>\$\<hash\>]
  ]
]

#v(1fr)
#text(size: 14pt)[Source : OWASP, #link("https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html")[_Password Storage Cheat Sheet_] (Upgrading Legacy Hashes)]

== 3.3 - Attaques en ligne et hors ligne

- *Hors ligne* : l'attaquant a la BDD et teste à l'infini sur son GPU : seul le hash lent protège
- *En ligne* : l'attaquant passe par le formulaire de connexion, et on peut le freiner
  - Limiter le nombre d'essais (*rate limiting*), délais croissants, verrouillage temporaire
  - *MFA* : un mot de passe volé ne suffit plus
  - Détecter le *credential stuffing* (mots de passe réutilisés issus d'autres fuites)

== 3.4 - Refuser les mots de passe déjà fuités

- *Pwned Passwords* (HIBP) : des centaines de millions de mots de passe issus de fuites, interrogeables par API
- *k-anonymity* : on envoie seulement les *5 premiers caractères* du SHA-1, jamais le mot de passe

#v(0.3em)
#align(center)[
  #tbox(fill: white)[
    #mono(size: 0.7em)[GET api.pwnedpasswords.com/range/5BAA6]
  ]

  #v(0.2em)
  #text(size: 0.8em)[La réponse liste les suffixes de hash et leur nombre d'occurrences :]

  #tbox(fill: white)[
    #mono(size: 0.6em)[1E4C9B93F3F0682250B6CF8331B7EE68FD8:52373976]
  ]

  #text(size: 0.8em)[Le suffixe de `password` (SHA-1 `5BAA61E4…`) apparaît 52 373 976 fois]
]

#v(1fr)
#text(size: 14pt)[Source : #link("https://haveibeenpwned.com/API/v3#PwnedPasswords")[haveibeenpwned.com/API/v3]]

== 3.5 - Les autres secrets : clés d'API, tokens

- Une clé d'API générée pour un utilisateur est un secret qu'*on stocke* : à traiter *comme un mot de passe*
- *Ne stocker que son hash* : la clé n'est affichée qu'une seule fois à la création
- Clé générée aléatoirement (CSPRNG, ≥ 128 bits) : l'entropie est déjà élevée, un hash rapide (SHA-256) suffit, pas besoin de sel ni de hash lent
- Comparer les hashs en *temps constant*, prévoir *révocation* et *rotation*
- Un *préfixe non secret* (ex. `sk_live_`) permet d'identifier la clé sans la révéler, et de la détecter si elle fuit

#v(1fr)
#text(size: 14pt)[Source : OWASP, #link("https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html")[_REST Security Cheat Sheet_]]

#speaker-note[
  Différence avec un mot de passe humain : une clé aléatoire n'est pas devinable, donc le hash lent (Argon2id, etc.) n'apporte rien ; le hash sert uniquement à ne pas exposer la clé en cas de fuite de la base. Les secrets dans git, logs ou images Docker relèvent de la consommation, hors sujet ici.
]

= 4 - Ouverture

== 4.1 - Pardon ?!?

#align(center + horizon)[
  #crop("rsc/anthropic-pqc-statement.png", 2770, 700, 40, 1980, 880, width: 90%)
]

#v(1fr)
#text(size: 14pt)[Source : #link("https://www.anthropic.com/news/joint-statement-post-quantum-cryptography")[Anthropic, _Joint statement on transition to post-quantum cryptography_] (2 décembre 2026)]

#speaker-note[
  - 9 géants de la tech signent une déclaration commune (2 décembre)
  - Message : migrer vers les algos post-quantiques du NIST, au plus vite
  - Des concurrents alignés sur la sécurité : rare
]

== 4.2 - L'avis de l'ANSSI

#align(center + horizon)[
  #crop("rsc/anssi-avis-ia-crypto.png", 2600, 0, 0, 2600, 1128, width: 90%)
]

#v(1fr)
#text(size: 14pt)[Source : ANSSI, #link("https://cyber.gouv.fr/actualites/avis-de-lanssi-sur-avancees-permises-par-lia-et-leur-impact-sur-la-cryptographie/")[_Avis de l'ANSSI sur les publications récentes concernant les avancées permises par l'IA et leur impact sur la cryptographie_] (4 décembre 2026)]

#speaker-note[
  - Anthropic a publié des travaux sur les réseaux euclidiens (base de ML-KEM, ML-DSA)
  - Attaque théorique : > 2^1000 opérations quantiques (≈ 2^256 électrons dans l'univers), donc non praticable
  - Reco ANSSI : migrer, hybrider, être crypto-agile
  - Systèmes sensibles migrés d'ici fin 2030 : lisez l'avis
]

== 4.3 - L'informatique quantique, en très bref

#side("269B", size: 5em)[
  - Un ordinateur classique manipule des *bits* (0 ou 1), un ordinateur quantique des *qubits*
  - Les qubits permettent des algorithmes qui exploitent des interférences : *pas* un « essai de toutes les possibilités en même temps »
  - Utile seulement pour *certains problèmes*, pas pour accélérer tout calcul
  - Deux algorithmes importants pour la crypto :
    - *Shor* : factorisation et logarithme discret
    - *Grover* : recherche par force brute
]

#speaker-note[
  - Très simplifié : pas un ordinateur classique « en plus rapide »
  - Machines actuelles trop petites pour casser de la crypto réelle
  - « Harvest now, decrypt later » : on stocke aujourd'hui, on déchiffre demain
]

== 4.4 - Quantique : qui est menacé ?

#grid(
  columns: (1fr, 1fr),
  column-gutter: 1em,
  tbox(fill: dy-yellow)[
    *Shor* : casse les maths
    - RSA, Diffie-Hellman, courbes elliptiques (ECDSA, ECDH)
    - Temps polynomial : *cassés*
    - Ce ne sont *pas* des fonctions de hash
  ],
  tbox[
    *Grover* : accélération quadratique
    - Sécurité divisée par 2 en bits : SHA-256 reste à environ 128 bits face à une préimage
    - Hash : *pas cassés*, la marge reste confortable
    - Argon2, scrypt, bcrypt : peu affectés (Grover se parallélise mal, coût mémoire)
  ],
)

#speaker-note[
  - Le quantique bouscule-t-il le hachage ? Pas vraiment : ce qui tombe, c'est l'asymétrique (Shor)
  - Grover : sécurité divisée par 2, SHA-256 garde ~128 bits
  - Collisions (BHT) : gain théorique, mais énorme mémoire quantique
  - MD5 / SHA-1 : à bannir pour des raisons classiques
  - Un mot de passe faible reste faible
]

#speaker-note[
  Temps polynomial : le temps croît comme une puissance de la taille de l'entrée (n², n³…), donc faisable même pour de grandes clés. Les attaques classiques sur RSA / courbes elliptiques sont super-polynomiales : doubler la clé les met hors de portée. Shor supprime cette barrière.

  2^(n^α) → n^k, avec k petit (≈ 3)
]

== 4.5 - Ce qu'il faut retenir

- *Hash et mots de passe* : rien de cassé par le quantique. Argon2id, sel et poivre restent valables
- Le vrai chantier : la *cryptographie à clé publique* (échanges de clés, signatures), vers ML-KEM et ML-DSA (NIST)
- Rester *crypto-agile* et hybrider (recommandations ANSSI)

#speaker-note[
  - Hash lents, sel, poivre : tout reste valable
  - Concernés : nos usages de clé publique (TLS, JWT, certificats)
  - Symétrique, non traité (actu trop mouvante) : attaque Anthropic sur AES réduit à 6 tours (juillet), impraticable, AES complet non touché
  - Anthropic et OpenAI annoncent des failles non détaillées ; selon la presse, plutôt P-256 (non confirmé)
  - ANSSI v3.00 (via keylength.com) : clés ≥ 192 bits, empreintes ≥ 384 bits en post-quantique. À vérifier
]

== 4.6 - Et après ? Le passwordless ?

#side("1F511", size: 5em)[
  - *Passkeys* (WebAuthn / FIDO2) : une paire de clés remplace le mot de passe
  - Clé privée sur l'appareil (biométrie / PIN), *clé publique* seule côté serveur
  - Rien à hasher, saler ou cracker : une fuite de base ne donne rien
  - Résistant au phishing (clé liée au domaine)
  - Limites : récupération de compte, synchronisation des appareils, support des navigateurs & applicatifs
  - En attendant : *protégeons bien les mots de passe*
]

#speaker-note[
  - Les passkeys reposent sur de l'asymétrique : à relier au quantique (migration post-quantique)
  - Garder un mot de passe en secours : tout ce qu'on a vu reste utile
]

== Merci ! Questions ?

#align(center + horizon)[
  #side("1F44B", size: 3em)[
    #link("https://github.com/Nephylhim/secrets-for-dummies")
  ]

  #grid(
    columns: 2,
    column-gutter: 2em,
    align: horizon,
    image("rsc/rickroll.png", height: 55%),
    image("rsc/qrcode_lien_github.png", height: 55%),
  )
]

#speaker-note[
  - Question utilisation shell / customisation pr autre talk
]

== Le vrai QR code

#align(center + horizon)[
  #link("https://github.com/Nephylhim/secrets-for-dummies")

  #v(0.5em)
  #image("rsc/qrcode_lien_github.png", height: 70%)
]

#speaker-note[
  Slide de secours si quelqu'un n'a pas réussi à scanner le bon QR code sur la slide précédente (l'autre était une blague).
]

== Secours - 2.1, le chiffrement en détail

#grid(
  columns: (1fr, 1fr),
  column-gutter: 1.5em,
  align: horizon,
  [
    *Chiffrer*

    #mono(size: 0.8em)[clé + "azerty" → U2FsdGVk…]

    - Même clé pour chiffrer et déchiffrer (symétrique) ou paire clé publique/privée (asymétrique)
    - Toujours *réversible* : c'est le but (on veut pouvoir relire la donnée plus tard)
  ],
  [
    *Déchiffrer*

    #mono(size: 0.8em)[clé + U2FsdGVk… → "azerty"]

    - Sans la clé : donnée illisible
    - Avec la clé : donnée d'origine récupérée *telle quelle*
  ],
)

#v(1fr)
#text(size: 14pt, style: "italic")[Slide de secours, à utiliser seulement si le public a besoin d'une explication plus détaillée du chiffrement pour suivre la slide 2.1.]

#speaker-note[
  Slide de secours (hors du déroulé normal), à sortir uniquement si quelqu'un ne voit pas ce qu'est le chiffrement en 2.1. Le point clé à faire ressortir : le chiffrement est *fait pour* être réversible (chiffrer puis déchiffrer pour retrouver la donnée d'origine), contrairement au hash (2.3) qui est volontairement à sens unique. C'est exactement pour ça que le chiffrement ne convient pas pour stocker des mots de passe : on ne veut jamais pouvoir les relire en clair.
]

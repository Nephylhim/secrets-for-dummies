# AGENT.md

## Project overview

`secrets-for-dummies` is a small educational repo demonstrating password
hashing and hash-cracking with [hashcat](https://hashcat.net/hashcat/).
It hashes a local wordlist (`passwords.txt`) with different algorithms and
then recovers the plaintexts from the hashes using a dictionary attack
against `example.dict`.

Layout:
- `passwords.txt` — plaintext sample passwords used as input.
- `example.dict` — dictionary/wordlist used for cracking attempts.
- `01-md5/` — MD5 hashing (`hash-command.sh`) and cracking: dictionary attack
  (`crack-hashes.sh`, mode `-m 0`) and brute-force mask attack
  (`bruteforce-crack.sh`, mode `-m 0 -a 3`, charset `?l?d`, length 1-8).
- `02-sha512/` — SHA-512 hashing (`sha512-command.sh`) and cracking (`crack-hashes.sh`, mode `-m 1700`).
- `03-pbkdf2/` — PBKDF2-HMAC-SHA512 hashing (`pbkdf2-command.sh`, 220 000 iterations,
  no salt, hashcat's `sha512:iterations:salt:hash` format) and cracking
  (`crack-hashes.sh`, mode `-m 12100`).
- `04-salt/` — salted PBKDF2-HMAC-SHA512 hashing (`salt-command.sh`, same
  algorithm/iterations as `03-pbkdf2/` but with a random salt per entry,
  hashcat's `sha512:iterations:salt:hash` format) and cracking
  (`crack-hashes.sh`, mode `-m 12100`), showing identical passwords get
  different hashes but the salt alone doesn't stop a dictionary attack
  against most entries. One entry (`gina` / `finistdevs29`) is intentionally
  not cracked by that dictionary attack; `mutation-crack.sh` cracks it with
  a dedicated one-word dictionary (`finistdevs.dict`) plus a hashcat rule
  file instead, showing `best64.rule` fails (no `$2 $9` rule) but
  `rockyou-30000.rule` succeeds.

Each `*/hashes.txt` file is generated output, not hand-written; regenerate it
by re-running the corresponding `hash-command.sh` / `sha512-command.sh` /
`pbkdf2-command.sh` / `salt-command.sh` script. `*/cracked.txt`,
`01-md5/cracked-bruteforce.txt` and `04-salt/cracked-mutation.txt` are also
generated output from their respective cracking scripts and safe to
delete/regenerate.

## Environment

Developed and run on **WSL2 (Ubuntu 24.04)** with an NVIDIA GPU
(RTX 4080). GPU acceleration uses hashcat's **CUDA** backend — WSL exposes
the host GPU driver via `/usr/lib/wsl/lib/libcuda.so`, so hashcat only needs
the CUDA runtime compiler (`libnvrtc`) installed inside the distro, not a
full Linux display driver.

## Setup

```bash
# hashcat itself
sudo apt update
sudo apt install -y hashcat

# CUDA toolkit for WSL (provides libnvrtc for hashcat's CUDA backend)
# Use NVIDIA's WSL-Ubuntu repo, NOT a driver-bundled CUDA/driver package —
# WSL already provides the GPU driver, installing another one will conflict.
wget https://developer.download.nvidia.com/compute/cuda/repos/wsl-ubuntu/x86_64/cuda-keyring_1.1-1_all.deb
sudo dpkg -i cuda-keyring_1.1-1_all.deb
sudo apt update
sudo apt install -y cuda-toolkit-12-6
```

Verify GPU detection:

```bash
hashcat -I   # should list a "CUDA Info" section with the NVIDIA GPU
hashcat -b   # benchmark
```

## Usage

Each algorithm directory has a `justfile` wrapping its scripts: `just hash`
regenerates `hashes.txt` from `../passwords.txt`, `just crack` runs the
hashcat dictionary attack, `just clean` removes the cracked output(s), and
plain `just` runs `hash` + `crack` in order. `01-md5/` additionally has
`just bruteforce` for the mask attack (`bruteforce-crack.sh`). `04-salt/`
additionally has `just mutation` for the `gina`/`finistdevs29` mutation-rule
demo (`mutation-crack.sh`).

```bash
cd 01-md5 && just        # or: ./hash-command.sh && ./crack-hashes.sh
cd 01-md5 && just bruteforce   # or: ./bruteforce-crack.sh
cd 02-sha512 && just      # or: ./sha512-command.sh && ./crack-hashes.sh
cd 03-pbkdf2 && just      # or: ./pbkdf2-command.sh && ./crack-hashes.sh
cd 04-salt && just        # or: ./salt-command.sh && ./crack-hashes.sh
cd 04-salt && just mutation   # or: ./mutation-crack.sh (after `just hash`)
```

Cracked plaintexts are written to `cracked.txt` (dictionary attack),
`cracked-bruteforce.txt` (brute-force, `01-md5/` only) or
`cracked-mutation.txt` (mutation-rule demo, `04-salt/` only) in each
directory.

## Conventions

- Scripts are POSIX-ish bash, executable (`chmod +x`), called from within
  their own directory (they reference `../passwords.txt` / `../example.dict`
  relative to `$(pwd)`). `just` changes into the justfile's directory before
  running recipes, so this still holds when invoked via `just`.
- Call the system `hashcat` binary directly (no `HASHCAT_DIR` env var, no
  `hashcat.exe`/Windows build).
- Keep hash mode numbers (`-m`) in sync with hashcat's mode for the
  algorithm used in that directory (MD5 = 0, SHA-512 = 1700,
  PBKDF2-HMAC-SHA512 (salted or not) = 12100).
- Each algorithm directory's `justfile` wraps its existing scripts
  (`hash` → `*-command.sh`, `crack` → `crack-hashes.sh`, `01-md5/`'s
  `bruteforce` → `bruteforce-crack.sh`, `04-salt/`'s `mutation` →
  `mutation-crack.sh`) plus a `clean` recipe
  (`rm -f cracked.txt cracked-bruteforce.txt` /
  `rm -f cracked.txt cracked-mutation.txt`); keep recipe names consistent
  across directories and update it if a script is renamed.
- hashcat keeps a potfile of previously cracked hashes and skips re-cracking
  them, so `-o`/`--outfile` only captures *newly* found hashes in that
  session. `crack-hashes.sh` always finishes with `hashcat --show -o
  cracked.txt` (after `rm -f cracked.txt`) so `cracked.txt` is complete even
  when every hash was already in the potfile from a previous run.
  `bruteforce-crack.sh` instead uses `--potfile-disable`, so its mask attack
  always computes every candidate for real instead of reusing results
  already known from `crack-hashes.sh` (same `hashes.txt`), keeping its
  timing representative of an actual brute force.
- `01-md5/crack-hashes.sh` and `bruteforce-crack.sh` pass `-d 1 -O`: device
  #1 is the CUDA GPU, device #2 is a slow CPU/OpenCL fallback — mixing both
  (hashcat's default) actually *reduces* total throughput due to
  workload-balancing overhead between devices of very different speed
  (benchmarked: 21.9 GH/s combined vs 33.5 GH/s GPU-only vs 52.8 GH/s
  GPU-only + `-O` for this MD5 mask attack). `-O` enables optimized kernels
  (faster, limited to passwords <= 32 chars, not an issue here).
- `passwords.txt` intentionally includes `finistdev` (9 chars, lowercase):
  it's outside `bruteforce-crack.sh`'s mask (length 1-8) and will never be
  cracked by either demo script — each extra character multiplies the
  brute-force keyspace by 36 (`36^9 ≈ 1.02*10^14` vs `36^8 ≈ 2.82*10^12`),
  which is the point (ties into slide 2.11, entropy vs length). Measured:
  isolating just this hash, `-d 1 -O` cracks it in ~7m14s at ~83 GH/s —
  too slow to demo live, so don't raise `--increment-max` for the live talk.
- `passwords.txt` also includes `finistdevs29` (12 chars): out of reach for
  the same brute-force reason as `finistdev`, and absent as-is from
  `example.dict`, so plain dictionary attacks never crack it either —
  `04-salt/salt-command.sh` assigns it to a 7th user (`gina`), so
  `04-salt/crack-hashes.sh`'s dictionary attack cracks the other 6 but
  leaves `gina` uncracked. It's only cracked by `04-salt/mutation-crack.sh`,
  which combines the dedicated one-word `04-salt/finistdevs.dict` with a
  hashcat rule file to append the `29` suffix — demonstrating
  dictionary+mutation attacks against a salted, slow-hashed (PBKDF2)
  password that resists both brute force and a plain dictionary alone.
- `04-salt/`'s `sha512:iterations:salt:hash` format reuses `03-pbkdf2/`'s
  mode 12100, but with a real random salt (one per user/`openssl rand -hex`)
  instead of an empty one — hashcat decodes the base64 salt field to raw
  bytes and feeds them to PBKDF2 as-is (verified against hashcat's own
  `--example-hashes -m 12100` output).
- `04-salt/mutation-crack.sh` attacks the same `hashes.txt` as
  `crack-hashes.sh` (all 7 users, not just `gina`): the other 6 don't match
  any `finistdevs` + rule candidate, so only `gina` gets cracked — showing
  the attack doesn't need to isolate a single hash to be viable.
- `04-salt/mutation-crack.sh` passes `-d 1 -S`: with only one dictionary
  word (`finistdevs.dict`) multiplied by a rule file, the keyspace is too
  small to fill the GPU's usual parallelism (hashcat warns about this
  itself); `-S` (host-side candidate generation) trades per-candidate
  latency for keeping the GPU fed, which hashcat's own output recommends
  for "small wordlist, large ruleset" attacks — measured: without `-S` the
  GPU reports 0 H/s and the CPU fallback alone would take ~2h for 30 000
  candidates; with `-S` the same attack (now against all 7 salts) finishes
  in well under a minute.

## Scope / ethics

This repo is for learning how hashing and password cracking work, using
only locally generated sample data. Do not use it against real/third-party
credentials.

## Slides (`slides/`)

The talk **« Secrets pour les nuls »** (French) is a Typst + touying deck.

**Goal of the talk:** approach security from the *attacker's point of view*
and make the attacker's job harder step by step, each slide adding a measure
or complexity (plaintext → encryption → hash → slow hash → rainbow tables vs
salt → dictionary/brute force vs strong passwords → pepper → …). Keep this
narrative order: never use a concept (bcrypt, Argon2id, pepper…) before it
has been introduced (open items are in `slides/todo.md`).

Files:
- `slides/main.typ`: the whole deck. `slides/dummies-theme.typ`: custom theme.
- `slides/plan.md`: the author's plan. `slides/todo.md`: remaining work.
- `slides/rsc/`: images; `rsc/icons/`: OpenMoji SVGs (no emoji font installed).
- `slides/justfile`: `just build`, `just watch`, `just notes`
  (`main-notes.pdf` with speaker notes, via `--input notes=1`).

Conventions:
- Slides are in **French**. Commit messages are in **English**, following
  Conventional Commits (`type(scope): description`).
- Every source is cited on the slide as a **clickable `#link(url)[…]`**.
- Personal remarks and extra material go in `#speaker-note[…]`, not on slides.
- Slide headings are numbered by section (`== 2.11 - Poivre`); renumber the
  following ones when inserting a slide. The footer counter skips title and
  section slides.
- Header/footer use absolute sizes (22pt base) so a `#set text(size: …)`
  inside a slide never changes them.
- Helpers in `main.typ`: `tbox`, `mono`, `db-table` (2 columns only; use
  `table` otherwise), `arrow`, `diff-hex`.
- If a slide overflows, Typst silently adds a page with the same title: after
  building, check consecutive pages for duplicate titles
  (`pdftotext -f N -l N main.pdf - | head -1`) and shrink the content.
- Preview a page: `typst compile main.typ /tmp/p{n}.png --ppi 60`.
- Figures must be verifiable (OWASP, NIST, hashcat benchmark…); flag
  anything computed or inferred (e.g. PBKDF2 speed extrapolated from 999
  iterations).


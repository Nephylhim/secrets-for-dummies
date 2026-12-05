# secrets-for-dummies

A small educational repo demonstrating password hashing (MD5, SHA-512,
PBKDF2-HMAC-SHA512) and GPU-accelerated hash cracking with
[hashcat](https://hashcat.net/hashcat/).

## Setup (WSL2 + NVIDIA GPU)

Tested on WSL2 (Ubuntu 24.04) with an NVIDIA GPU. WSL already exposes the
host's GPU driver to Linux, so you only need to install `hashcat` and the
CUDA runtime compiler (`libnvrtc`) it uses for GPU acceleration — **do not**
install a Linux NVIDIA display driver or a driver-bundled CUDA package, as
that will conflict with WSL's own GPU passthrough.

```bash
# hashcat
sudo apt update
sudo apt install -y hashcat

# CUDA toolkit for WSL (provides libnvrtc for hashcat's CUDA backend)
wget https://developer.download.nvidia.com/compute/cuda/repos/wsl-ubuntu/x86_64/cuda-keyring_1.1-1_all.deb
sudo dpkg -i cuda-keyring_1.1-1_all.deb
sudo apt update
sudo apt install -y cuda-toolkit-12-6
```

Verify the GPU is detected:

```bash
hashcat -I   # look for a "CUDA Info" section listing your NVIDIA GPU
hashcat -b   # benchmark
```

## Usage

Each algorithm directory has a `justfile` with recipes: `hash` regenerates
`hashes.txt` from `../passwords.txt`, `crack` runs the hashcat dictionary
attack against it, and `clean` removes the cracked output(s). Plain `just`
runs `hash` + `crack` in order (requires
[`just`](https://github.com/casey/just)). `01-md5/` additionally has a
`bruteforce` recipe for a hashcat mask attack (lowercase + digits, length
1-8), run with `--potfile-disable` so its timing reflects a real brute
force instead of reusing results from `crack`. Both MD5 scripts use
`-d 1 -O` (GPU-only, optimized kernels) for best throughput. `04-salt/`
hashes with a random salt per entry (PBKDF2-HMAC-SHA512, like `03-pbkdf2/`)
and additionally has a `mutation` recipe demonstrating a dictionary +
hashcat rule-file attack against one of its users (`gina`, password
`finistdevs29`) who resists both brute force and a plain dictionary.
`05-pepper/` additionally concatenates a pepper to the password *before*
hashing (`PBKDF2(password + pepper, salt)`, the "avant" strategy): its
`crack` recipe (no pepper) never cracks anything, while its
`crack-with-pepper` recipe appends the pepper to the same dictionary and
reruns hashcat, cracking all 6 in ~2 min at full GPU speed — showing a
pepper only helps as long as it isn't leaked alongside the hashes.

Two passwords (`finistdev`, 9 chars, and `finistdevs29`, 12 chars) are
intentionally never cracked by the MD5/dictionary demos: they're past the
mask's length limit, and each extra character multiplies the brute-force
search space by 36 — illustrating why password length matters more than it
may seem. `finistdevs29` is only cracked by `04-salt`'s dedicated
mutation-rule demo (see below).

```bash
cd 01-md5 && just
cd 01-md5 && just bruteforce
cd 02-sha512 && just
cd 03-pbkdf2 && just
cd 04-salt && just
cd 04-salt && just mutation
cd 05-pepper && just
cd 05-pepper && just crack-with-pepper
```

Cracked plaintexts are written to `cracked.txt` (dictionary attack),
`cracked-bruteforce.txt` (brute-force, `01-md5/` only),
`cracked-mutation.txt` (mutation-rule demo, `04-salt/` only) or
`cracked-with-pepper.txt` (pepper demo, `05-pepper/` only) in each
directory.

## Slides (`slides/`)

The repo also contains the slides of the talk **« Secrets pour les nuls »**
(in French), written with [Typst](https://typst.app/) and
[touying](https://typst.app/universe/package/touying/).

The goal of the talk is to approach security **from the attacker's point of
view**: we start from a plaintext database, then add measures one by one
(hash, slow hash, salt, pepper…), each one making the attacker's work harder.

```bash
cd slides
just build   # main.pdf
just watch   # recompile on change
just notes   # main-notes.pdf: slides + speaker notes on a second screen
```

- `main.typ`: the deck. `dummies-theme.typ`: custom theme (yellow / black / cream).
- `plan.md`: the original plan. `todo.md`: remaining work.
- `rsc/`: images and icons.

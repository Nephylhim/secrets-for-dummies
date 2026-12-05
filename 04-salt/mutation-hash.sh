#!/bin/bash
# Hash "finistdevs29" (voir ../passwords.txt) avec un sel aléatoire, comme
# salt-command.sh, pour la démo de règles de mutation ci-dessous.

rm -f hashes-mutation.txt

pw="finistdevs29"
salt_hex=$(openssl rand -hex 8)
hash_line=$(python3 -c "
import sys, hashlib, base64
pw, salt_hex = sys.argv[1].encode(), sys.argv[2]
salt = bytes.fromhex(salt_hex)
h = hashlib.pbkdf2_hmac('sha512', pw, salt, 220000, dklen=64)
print('sha512:220000:' + base64.b64encode(salt).decode() + ':' + base64.b64encode(h).decode())
" "$pw" "$salt_hex")
echo "$hash_line" > hashes-mutation.txt

echo "Mot de passe : $pw (sel : $salt_hex)"

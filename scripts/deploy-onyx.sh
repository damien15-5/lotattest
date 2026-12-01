#!/bin/sh
set -eu
export PATH="$HOME/.gno/bin:$HOME/.local/bin:$PATH"
addr=g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule
rpc=https://rpc.onyx.testnets.gno.land:443
pkg="gno.land/r/$addr/lotattest"
cd "$(dirname "$0")/.."
balance=$(gnokey query "bank/balances/$addr" -remote "$rpc")
printf '%s\n' "$balance"
if ! printf '%s\n' "$balance" | grep -Eq '[1-9][0-9]*ugnot'; then
  printf '%s\n' 'No positive ugnot balance confirmed. Complete the Onyx faucet first; no deployment attempted.' >&2
  exit 1
fi
exec gnokey maketx addpkg -pkgpath "$pkg" -pkgdir . -gas-fee 500000ugnot -gas-wanted 50000000 -chainid onyx-1 -remote "$rpc" tavern-deploy

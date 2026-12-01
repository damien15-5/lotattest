# LotAttest

A public property-listing evidence trail built as a Gno realm. Sellers publish a location, price band and SHA-256 evidence digest. Other addresses record a specific supporting observation or flag; readers see the full trail. No purchase funds pass through the realm. This is a prototype, not legal title, identity verification or proof that a claim or document is genuine.

## Try it

**Onyx:** not deployed yet. The faucet and a signed deploy transaction are still required. Do not use the local screenshots as evidence of a testnet deployment.

On gnoweb, open the realm's Content tab. Open a listing to inspect the seller, digest and observations, or visit the clearly marked synthetic sample. In Actions, connect a wallet and call:

1. `Publish(place, price, sha256)`: provide a short approximate location, a price band, and 64 lowercase hex characters from `sha256sum evidence-file`. Keep the evidence itself private and share it separately with trusted reviewers.
2. A different address calls `Attest(id, kind, note)` with `support` or `flag` and a concrete observation. Each address gets one permanent signal per listing.
3. The seller can call `Close(id)`; the listing and observations remain public, and no further signals are accepted.

Do not put personal information, secrets, private documents or precise sensitive location data on-chain. All fields and observations are public and permanent. Input fields accept ASCII letters, numbers, spaces, commas, periods, colons and hyphens; place is at most 100 bytes, price 60, note 160. A hash is a commitment, not proof of ownership. Anyone can create multiple addresses, coordinate signals, lie, or post another person's details. No identity checks, dispute adjudication, corrections, stake, cooling period, pagination, or moderation are implemented. Review and independent legal due diligence are essential before any payment. The prototype has not received a security audit.

## Architecture

`lotattest.gno` contains persistent listing and signal state, input validation, crossing actions and Markdown `Render`. The signer is taken from transaction context; a seller cannot signal their own listing, duplicate addresses are rejected, and only the seller can close. A flag changes an open listing to FLAGGED regardless of support count; CLOSED takes precedence. No score is represented as verification. Testnet data starts empty; the synthetic walkthrough is static and is not an on-chain listing. `lotattest_test.gno` exercises success, permissions, validation and status transitions.

## Test and run locally

Requires Gno v1.8.0 and its matching source/standard libraries. If the binary's compiled-in root is unavailable, clone the v1.8.0 Gno repository into a location you control and set `GNOROOT` to it. Add the toolchain to your path:

```sh
export PATH="$HOME/.gno/bin:$HOME/.local/bin:$PATH"
export GNOROOT=/path/to/gno-v1.8.0
gno fmt -diff ./...
gno lint ./...
gno test ./...
gnodev local -root "$GNOROOT" .
```

Open `http://localhost:8888/r/g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule/lotattest`. gnodev is a temporary local chain; its state disappears on restart. Its logs may contain development mnemonics: store them securely. Use separate local test keys and no real customer data. For transaction examples, see Actions in gnoweb; it generates commands for the connected wallet.

## Deploy to Onyx

The existing development key `tavern-deploy` has public address `g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule`, matching `gnomod.toml`. On the faucet at https://faucet.gno.land choose **Onyx**, enter that address, complete hCaptcha yourself, and request 200–300 GNOT. Do not bypass the captcha. Verify funds and run from this directory:

```sh
export PATH="$HOME/.gno/bin:$HOME/.local/bin:$PATH"
ADDR=g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule
RPC=https://rpc.onyx.testnets.gno.land:443
PKG=gno.land/r/$ADDR/lotattest
gnokey query bank/balances/$ADDR -remote "$RPC"
gnokey maketx addpkg -pkgpath "$PKG" -pkgdir . -gas-fee 500000ugnot -gas-wanted 50000000 -chainid onyx-1 -remote "$RPC" tavern-deploy
```

Only run addpkg after the balance query shows sufficient funds. The command prompts for the key password. After deployment, make a synthetic Publish transaction via Actions, record the transaction hash, and verify the listing at `https://latest.testnets.gno.land/r/g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule/lotattest`. Gas and storage deposit depend on chain conditions; simulate and adjust if necessary. Update the submission and status only after verifying the real transaction.

## References

[Gno getting started](https://docs.gno.land/builders/getting-started/) · [Gno realm model](https://docs.gno.land/resources/realms/) · [Gnome Tavern](https://dorahacks.io/hackathon/gnome-tavern/detail)

Alternatively, run `./scripts/deploy-onyx.sh` after funding; it checks for a positive reported ugnot balance and stops otherwise. Check the reported amount is enough for fees and deposit.

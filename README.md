# LotAttest

LotAttest is a public property-listing evidence trail built as a self-contained Gno realm. A seller publishes an approximate place, price band and SHA-256 digest, then can append more evidence digests. Other addresses can record one supporting observation or flag. The seller can close the listing without deleting its history. No purchase funds are held; this is not legal title, identity validation, or proof that a document or claim is genuine.

## Use the board

Open the realm in gnoweb. The board has all, open, flagged and closed filters, a clearly labelled synthetic SAMPLE walkthrough, and an in-page Publish form. Open a listing to inspect its seller, evidence pack, observations, timestamps and chain heights. Active listings offer forms for:

1. `Publish(place, price, sha256)` records the initial evidence as `other` with label `Initial evidence`.
2. `AddEvidence(id, kind, sha256, label)` appends seller-supplied evidence while open. Kinds are `survey`, `photo`, `title-scan` and `other`.
3. `Attest(id, kind, note)` records one permanent `support` or `flag` per address. The seller cannot signal their own listing.
4. `Close(id)` is seller-only; evidence and observations remain visible and no further additions or signals are accepted.

Each digest must be 64 lowercase hexadecimal characters; compute it locally, for example with `sha256sum evidence-file`. Share the file separately and compare its hash. All content is public and permanent: do not post private documents, personal information, secrets or sensitive precise locations. Place and evidence label are limited to 100 bytes, price to 60, and observation to 160. Text permits ASCII letters, digits, spaces, commas, periods, colons and hyphens only.

A flag makes an open listing FLAGGED; CLOSED takes precedence. Anyone can create multiple addresses, coordinate signals or lie. There is no identity check, dispute adjudication, correction, stake, pagination or moderation. Investigate independently and seek appropriate legal advice before paying. The prototype has not been audited.

## Test and run locally

Requires Gno v1.8.0 and matching source and standard libraries:

```sh
export PATH="$HOME/.gno/bin:$HOME/.local/bin:$PATH"
export GNOROOT=/path/to/gno-v1.8.0
gno fmt -w ./...
gno lint ./...
gno test -v ./...
mkdir -p ../.secrets
chmod 700 ../.secrets
umask 077
gnodev local -root "$GNOROOT" . > ../.secrets/gnodev.log 2>&1
```

Open `http://localhost:8888/r/g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule/lotattest`. Local chain state is temporary. Logs may contain development credentials; keep them private and never fund or reuse local development accounts. Use synthetic data.

## Onyx status

**Not deployed.** The Onyx faucet requires the user to complete hCaptcha for `g16ypg4nwxx4v9t8ea0vx7vw945skae24qkw0ule`. `./scripts/deploy-onyx.sh` checks for a positive reported balance and stops if none is confirmed; do not submit addpkg without sufficient funds. After funding, independently check fees and deposit, deploy, and verify the actual transaction and realm before claiming a deployment.

## References

[Gno getting started](https://docs.gno.land/builders/getting-started/) · [Gno realm model](https://docs.gno.land/resources/realms/) · [Gnome Tavern](https://dorahacks.io/hackathon/gnome-tavern/detail)

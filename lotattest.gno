package lotattest

import (
	"chain/runtime/unsafe"
	"errors"
	"strconv"
	"strings"
)

type Signal struct {
	Who  address
	Kind string
	Note string
}
type Listing struct {
	ID      int
	Seller  address
	Place   string
	Price   string
	Digest  string
	Closed  bool
	Signals []Signal
}

var listings []*Listing

// plain restricts user content to a small, Markdown-safe alphabet.
func plain(s string, max int) bool {
	if len(s) == 0 || len(s) > max {
		return false
	}
	for _, c := range s {
		if !(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == ' ' || c == ',' || c == '.' || c == '-' || c == ':') {
			return false
		}
	}
	return strings.TrimSpace(s) != ""
}
func digestOK(s string) bool {
	if len(s) != 64 {
		return false
	}
	for _, c := range s {
		if !(c >= '0' && c <= '9' || c >= 'a' && c <= 'f') {
			return false
		}
	}
	return true
}
func listing(id int) *Listing {
	if id < 1 || id > len(listings) {
		return nil
	}
	return listings[id-1]
}

// Publish records a seller's public claim and SHA-256 digest, not the document itself.
func Publish(_ realm, place string, price string, sha256 string) (int, error) {
	if !plain(place, 100) || !plain(price, 60) {
		return 0, errors.New("place and price must be plain text within limits")
	}
	if !digestOK(sha256) {
		return 0, errors.New("digest must be 64 lowercase hexadecimal characters")
	}
	id := len(listings) + 1
	listings = append(listings, &Listing{ID: id, Seller: unsafe.OriginCaller(), Place: place, Price: price, Digest: sha256})
	return id, nil
}

// Attest records one immutable observation per address; the seller cannot signal their own listing.
func Attest(_ realm, id int, kind string, note string) error {
	l := listing(id)
	if l == nil {
		return errors.New("listing not found")
	}
	if l.Closed {
		return errors.New("listing is closed")
	}
	who := unsafe.OriginCaller()
	if who == l.Seller {
		return errors.New("seller cannot attest own listing")
	}
	if kind != "support" && kind != "flag" {
		return errors.New("kind must be support or flag")
	}
	if !plain(note, 160) {
		return errors.New("note must be plain text within 160 characters")
	}
	for _, s := range l.Signals {
		if s.Who == who {
			return errors.New("address already signalled")
		}
	}
	l.Signals = append(l.Signals, Signal{Who: who, Kind: kind, Note: note})
	return nil
}

// Close lets the original seller withdraw an active listing without deleting its history.
func Close(_ realm, id int) error {
	l := listing(id)
	if l == nil {
		return errors.New("listing not found")
	}
	if unsafe.OriginCaller() != l.Seller {
		return errors.New("only seller can close")
	}
	if l.Closed {
		return errors.New("already closed")
	}
	l.Closed = true
	return nil
}
func counts(l *Listing) (int, int) {
	a, b := 0, 0
	for _, s := range l.Signals {
		if s.Kind == "support" {
			a++
		} else {
			b++
		}
	}
	return a, b
}
func status(l *Listing) string {
	if l.Closed {
		return "CLOSED"
	}
	_, f := counts(l)
	if f > 0 {
		return "FLAGGED"
	}
	return "OPEN"
}
func Render(path string) string {
	path = strings.Trim(path, "/")
	if path == "sample" {
		return "# LotAttest · sample walkthrough\n\n> **Synthetic example only.** No property or person is real.\n\n## Example plot · Demo district\n\n**OPEN** · Asking band: NGN 10m to 15m\n\n- Seller posts a SHA-256 digest of an evidence file.\n- A second address supports the claim with an observation.\n- Another address flags a discrepancy. The board shows FLAGGED, not verified.\n\n[← Back to board](lotattest)\n"
	}
	if path != "" {
		id, err := strconv.Atoi(path)
		if err != nil || listing(id) == nil {
			return "# Listing not found\n\n[← Back to board](lotattest)"
		}
		return detail(listing(id))
	}
	out := "# LotAttest\n\n### A clearer trail before a property decision\n\nRecord a listing claim, anchor an evidence digest, and read public observations from other addresses. **Signals are claims, not verification or legal title.**\n\n[See a synthetic example](./lotattest:sample) · Use the **Actions** tab to publish or respond\n\n---\n\n## Listing board\n\n"
	if len(listings) == 0 {
		out += "No listings yet. Open Actions → Publish to create the first record.\n\n"
	}
	for i := len(listings) - 1; i >= 0; i-- {
		l := listings[i]
		a, b := counts(l)
		out += "### [" + l.Place + "](./lotattest:" + strconv.Itoa(l.ID) + ")\n\n**" + status(l) + "** · " + l.Price + " · " + strconv.Itoa(a) + " support / " + strconv.Itoa(b) + " flag\n\n"
	}
	return out + "---\n\n## How it works\n\n1. **Publish** a location, price band and SHA-256 evidence digest. Never upload private documents.\n2. **Attest** from a different address with `support` or `flag` and a specific observation. One signal per address.\n3. **Inspect** the evidence independently. A seller can close a listing; its history remains visible.\n\nAnyone can create addresses. Signals can be false or coordinated; a digest does not prove a document is authentic. No purchase funds are held here.\n"
}
func detail(l *Listing) string {
	a, b := counts(l)
	out := "# " + l.Place + "\n\n[← Listing board](lotattest)\n\n**" + status(l) + "** · Listing #" + strconv.Itoa(l.ID) + "\n\n## Seller's claim\n\n- **Asking band:** " + l.Price + "\n- **Seller address:** `" + string(l.Seller) + "`\n- **Evidence SHA-256:** `" + l.Digest + "`\n\nThe seller supplies this claim and digest. Obtain the file separately and compare its hash; this does not establish authenticity or ownership.\n\n## Public observations\n\n**" + strconv.Itoa(a) + " support · " + strconv.Itoa(b) + " flag**\n\n"
	if len(l.Signals) == 0 {
		out += "No observations yet.\n\n"
	}
	for _, s := range l.Signals {
		out += "- **" + strings.ToUpper(s.Kind) + "** · `" + string(s.Who) + "`  \n  " + s.Note + "\n"
	}
	return out + "\nUse Actions → Attest with this listing ID. One address can submit one permanent signal; seller addresses cannot signal their own listing. Closed listings accept no new signals.\n\n> Social records only. Verify identity, documents and title independently before paying anyone.\n"
}

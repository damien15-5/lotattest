package lotattest

import (
	"chain/runtime"
	"chain/runtime/unsafe"
	"errors"
	"strconv"
	"strings"
	"time"
)

type Stamp struct {
	At     time.Time
	Height int64
}
type Evidence struct {
	Kind   string
	Digest string
	Label  string
	Stamp  Stamp
}
type Signal struct {
	Who   address
	Kind  string
	Note  string
	Stamp Stamp
}
type Listing struct {
	ID        int
	Seller    address
	Place     string
	Price     string
	Published Stamp
	Evidence  []Evidence
	Closed    bool
	ClosedAt  Stamp
	Signals   []Signal
}

var listings []*Listing

func stamp() Stamp { return Stamp{At: time.Now(), Height: runtime.ChainHeight()} }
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
func Publish(_ realm, place string, price string, sha256 string) (int, error) {
	if !plain(place, 100) || !plain(price, 60) {
		return 0, errors.New("place and price must be plain text within limits")
	}
	if !digestOK(sha256) {
		return 0, errors.New("digest must be 64 lowercase hexadecimal characters")
	}
	id := len(listings) + 1
	now := stamp()
	listings = append(listings, &Listing{ID: id, Seller: unsafe.OriginCaller(), Place: place, Price: price, Published: now, Evidence: []Evidence{{Kind: "other", Digest: sha256, Label: "Initial evidence", Stamp: now}}})
	return id, nil
}
func AddEvidence(_ realm, id int, kind string, sha256 string, label string) error {
	l := listing(id)
	if l == nil {
		return errors.New("listing not found")
	}
	if l.Closed {
		return errors.New("listing is closed")
	}
	if unsafe.OriginCaller() != l.Seller {
		return errors.New("only seller can add evidence")
	}
	if kind != "survey" && kind != "photo" && kind != "title-scan" && kind != "other" {
		return errors.New("invalid evidence kind")
	}
	if !digestOK(sha256) {
		return errors.New("invalid digest")
	}
	if !plain(label, 100) {
		return errors.New("label must be plain text within 100 characters")
	}
	l.Evidence = append(l.Evidence, Evidence{Kind: kind, Digest: sha256, Label: label, Stamp: stamp()})
	return nil
}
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
	l.Signals = append(l.Signals, Signal{Who: who, Kind: kind, Note: note, Stamp: stamp()})
	return nil
}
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
	l.ClosedAt = stamp()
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
func icon(l *Listing) string {
	if l.Closed {
		return "archive"
	}
	if status(l) == "FLAGGED" {
		return "flag"
	}
	return "check-circle"
}
func when(s Stamp) string {
	return "ht " + strconv.FormatInt(s.Height, 10) + " · " + s.At.UTC().Format("02 Jan 2006, 15:04 UTC")
}
func button(href string, label string) string {
	return "<gno-button href=\"" + href + "\" label=\"" + label + "\" />\n"
}
func nav() string {
	return button("lotattest", "All") + button("./lotattest:open", "Open") + button("./lotattest:flagged", "Flagged") + button("./lotattest:closed", "Closed") + button("./lotattest:sample", "SAMPLE walkthrough")
}
func Render(path string) string {
	path = strings.Trim(path, "/")
	if path == "sample" {
		return "# SAMPLE · A listing walkthrough\n\n> [!NOTE] Synthetic example\n> All places, prices and observations on this page are SAMPLE data.\n\n<gno-frame>\n\n## SAMPLE Demo district\n\n<gno-icon name=\"flag\" /> **FLAGGED** · SAMPLE NGN 10m to 15m\n\nA seller anchors a survey digest. Another address flags a boundary discrepancy. The seller can close the listing while the observation remains visible.\n\n</gno-frame>\n\n> [!WARNING] Social record only\n> A digest and signals do not establish authenticity, identity or legal title. Investigate independently before paying.\n\n" + button("lotattest", "Back to board")
	}
	if path != "" && path != "open" && path != "flagged" && path != "closed" {
		id, err := strconv.Atoi(path)
		if err != nil || listing(id) == nil {
			return "# Listing not found\n\n" + button("lotattest", "Back to board")
		}
		return detail(listing(id))
	}
	out := "# LotAttest\n\n### A clearer trail before a property decision\n\nSeller claims, evidence digests and public observations in one enduring record.\n\n> [!WARNING] Social record only\n> Anyone can create addresses or make false claims. A digest does not establish authenticity, identity or legal title. Investigate independently before paying.\n\n" + nav() + "\n## Listing board\n\n"
	open, flagged, closed := 0, 0, 0
	for _, l := range listings {
		if status(l) == "OPEN" {
			open++
		} else if status(l) == "FLAGGED" {
			flagged++
		} else {
			closed++
		}
	}
	out += "**" + strconv.Itoa(open) + " open · " + strconv.Itoa(flagged) + " flagged · " + strconv.Itoa(closed) + " closed**\n\n<gno-columns>\n\n"
	shown := 0
	for i := len(listings) - 1; i >= 0; i-- {
		l := listings[i]
		if path != "" && strings.ToLower(status(l)) != path {
			continue
		}
		if shown > 0 {
			out += "<gno-columns-sep>\n\n"
		}
		shown++
		a, b := counts(l)
		out += "<gno-frame>\n\n<gno-icon name=\"" + icon(l) + "\" /> **" + status(l) + "** · #" + strconv.Itoa(l.ID) + "\n\n### " + l.Place + "\n\n" + l.Price + " · " + strconv.Itoa(len(l.Evidence)) + " evidence\n\n" + strconv.Itoa(a) + " support · " + strconv.Itoa(b) + " flag\n\nPublished " + when(l.Published) + "\n\n" + button("./lotattest:"+strconv.Itoa(l.ID), "Inspect trail") + "\n</gno-frame>\n\n"
	}
	if shown == 0 {
		out += "<gno-frame>\n\n### No listings in this view yet\n\nExplore the SAMPLE walkthrough or publish the first public claim below.\n\n</gno-frame>\n\n"
	}
	out += "</gno-columns>\n\n## Publish a listing\n\n> [!TIP] Public and permanent\n> Use an approximate place. Keep private documents and personal information off-chain; share files separately.\n\n<gno-form exec=\"Publish\">\n<gno-input name=\"place\" placeholder=\"Approximate place\" />\n<gno-input name=\"price\" placeholder=\"Asking price band\" />\n<gno-input name=\"sha256\" placeholder=\"64 lowercase hex SHA-256 digest\" />\n</gno-form>\n"
	return out
}
func detail(l *Listing) string {
	a, b := counts(l)
	id := strconv.Itoa(l.ID)
	out := "# " + l.Place + "\n\n" + button("lotattest", "Back to board") + "\n<gno-frame>\n\n<gno-icon name=\"" + icon(l) + "\" /> **" + status(l) + "** · Listing #" + id + "\n\n### Seller claim\n\n**Asking band:** " + l.Price + "  \n**Seller:** `" + string(l.Seller) + "`  \n**Published:** " + when(l.Published) + "\n\n"
	if l.Closed {
		out += "**Closed:** " + when(l.ClosedAt) + "\n\n"
	}
	out += "</gno-frame>\n\n> [!WARNING] Social record only\n> The seller supplies these claims and digests. Obtain files separately and investigate identity, authenticity and legal title independently.\n\n## Evidence pack\n\n"
	for _, e := range l.Evidence {
		out += "<gno-frame>\n\n<gno-icon name=\"document\" /> **" + e.Label + "** · " + e.Kind + "\n\n`" + e.Digest + "`  \n" + when(e.Stamp) + "\n\n</gno-frame>\n\n"
	}
	out += "## Public observations\n\n**" + strconv.Itoa(a) + " support · " + strconv.Itoa(b) + " flag**\n\n"
	if len(l.Signals) == 0 {
		out += "No observations yet.\n\n"
	}
	for _, s := range l.Signals {
		out += "- **" + strings.ToUpper(s.Kind) + "** · `" + string(s.Who) + "` · " + when(s.Stamp) + "  \n  " + s.Note + "\n\n"
	}
	if !l.Closed {
		out += "<gno-columns>\n\n<gno-frame>\n\n### Add an observation\n\nOne signal per address; the seller cannot signal.\n\n<gno-form exec=\"Attest\">\n<gno-input name=\"id\" value=\"" + id + "\" readonly=\"true\" />\n<gno-input name=\"kind\" type=\"radio\" value=\"support\" placeholder=\"Support\" />\n<gno-input name=\"kind\" type=\"radio\" value=\"flag\" placeholder=\"Flag\" />\n<gno-textarea name=\"note\" placeholder=\"Specific observation\" />\n</gno-form>\n\n</gno-frame>\n\n<gno-columns-sep>\n\n<gno-frame>\n\n### Seller actions\n\n<gno-form exec=\"AddEvidence\">\n<gno-input name=\"id\" value=\"" + id + "\" readonly=\"true\" />\n<gno-input name=\"kind\" type=\"radio\" value=\"survey\" placeholder=\"Survey\" />\n<gno-input name=\"kind\" type=\"radio\" value=\"photo\" placeholder=\"Photo\" />\n<gno-input name=\"kind\" type=\"radio\" value=\"title-scan\" placeholder=\"Title scan\" />\n<gno-input name=\"kind\" type=\"radio\" value=\"other\" placeholder=\"Other\" />\n<gno-input name=\"sha256\" placeholder=\"64 lowercase hex SHA-256 digest\" />\n<gno-input name=\"label\" placeholder=\"Evidence label\" />\n</gno-form>\n\n<gno-form exec=\"Close\">\n<gno-input name=\"id\" value=\"" + id + "\" readonly=\"true\" />\n</gno-form>\n\n</gno-frame>\n\n</gno-columns>\n"
	}
	return out
}

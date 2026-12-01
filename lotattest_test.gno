package lotattest

import (
	"chain/runtime"
	"strings"
	"testing"
)

const hash = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
const seller address = "g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5"
const witness address = "g1ecely4gjy0yl6s9kt409ll330q9hk2lj9ls3ec"
const other address = "g1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqmcn030"

func reset() { listings = nil }
func TestFlow(cur realm, t *testing.T) {
	reset()
	testing.SetOriginCaller(seller)
	id, err := Publish(cross(cur), "Demo district", "NGN 10m to 15m", hash)
	if err != nil || id != 1 {
		t.Fatal("publish failed")
	}
	if Attest(cross(cur), id, "support", "Seller self vote") == nil {
		t.Fatal("self vote accepted")
	}
	testing.SetOriginCaller(witness)
	if Attest(cross(cur), id, "support", "Saw the survey") == nil {
	} else {
		t.Fatal("support failed")
	}
	if Attest(cross(cur), id, "flag", "Second vote") == nil {
		t.Fatal("duplicate accepted")
	}
	if Close(cross(cur), id) == nil {
		t.Fatal("non seller closed")
	}
	testing.SetOriginCaller(other)
	if Attest(cross(cur), id, "flag", "Boundary differs") != nil {
		t.Fatal("flag failed")
	}
	if !strings.Contains(Render("1"), "FLAGGED") || !strings.Contains(Render("1"), "Boundary differs") {
		t.Fatal("missing flag")
	}
	testing.SetOriginCaller(seller)
	if Close(cross(cur), id) != nil {
		t.Fatal("close failed")
	}
	if Close(cross(cur), id) == nil {
		t.Fatal("duplicate close accepted")
	}
	testing.SetOriginCaller(other)
	if Attest(cross(cur), id, "support", "Late") == nil {
		t.Fatal("closed accepted vote")
	}
	if !strings.Contains(Render(""), "CLOSED") {
		t.Fatal("board missing closed")
	}
}
func TestValidation(cur realm, t *testing.T) {
	reset()
	testing.SetOriginCaller(seller)
	if _, e := Publish(cross(cur), "", "10", hash); e == nil {
		t.Fatal("empty accepted")
	}
	if _, e := Publish(cross(cur), "[bad]", "10", hash); e == nil {
		t.Fatal("markdown accepted")
	}
	if _, e := Publish(cross(cur), "Place", "10", "abc"); e == nil {
		t.Fatal("bad digest accepted")
	}
	if _, e := Publish(cross(cur), "Place", "10", hash); e != nil {
		t.Fatal(e)
	}
	testing.SetOriginCaller(witness)
	if Attest(cross(cur), 9, "flag", "test") == nil {
		t.Fatal("missing listing")
	}
	if Attest(cross(cur), 1, "maybe", "test") == nil {
		t.Fatal("invalid kind")
	}
	if Attest(cross(cur), 1, "flag", "") == nil {
		t.Fatal("empty note")
	}
	if !strings.Contains(Render("sample"), "Synthetic") || !strings.Contains(Render("bad"), "not found") {
		t.Fatal("render routes")
	}
}

func TestEvidenceAndStamps(cur realm, t *testing.T) {
	reset()
	testing.SetOriginCaller(seller)
	id, err := Publish(cross(cur), "SAMPLE Place", "SAMPLE 10", hash)
	if err != nil {
		t.Fatal(err)
	}
	l := listing(id)
	if len(l.Evidence) != 1 || l.Evidence[0].Stamp != l.Published || l.Published.At.UTC().Format("02 Jan 2006, 15:04 UTC") != "13 Feb 2009, 23:31 UTC" {
		t.Fatal("publish stamp")
	}
	if l.Published.Height != runtime.ChainHeight() {
		t.Fatal("publish height")
	}
	for _, k := range []string{"survey", "photo", "title-scan", "other"} {
		if AddEvidence(cross(cur), id, k, hash, "SAMPLE document") != nil {
			t.Fatal("valid evidence rejected")
		}
	}
	if len(l.Evidence) != 5 || l.Evidence[1].Stamp.Height != runtime.ChainHeight() || l.Evidence[1].Stamp.At != l.Published.At {
		t.Fatal("evidence pack stamp")
	}
	if AddEvidence(cross(cur), id, "bad", hash, "label") == nil || AddEvidence(cross(cur), id, "photo", strings.ToUpper(hash), "label") == nil || AddEvidence(cross(cur), id, "photo", hash, "[bad]") == nil || AddEvidence(cross(cur), 99, "photo", hash, "label") == nil {
		t.Fatal("invalid evidence accepted")
	}
	testing.SetOriginCaller(witness)
	if AddEvidence(cross(cur), id, "photo", hash, "label") == nil {
		t.Fatal("non seller evidence")
	}
	if Attest(cross(cur), id, "flag", "SAMPLE concern") != nil {
		t.Fatal("attest")
	}
	if l.Signals[0].Stamp.Height != runtime.ChainHeight() || l.Signals[0].Stamp.At != l.Published.At {
		t.Fatal("signal stamp")
	}
	testing.SetOriginCaller(seller)
	if Close(cross(cur), id) != nil {
		t.Fatal("close")
	}
	if l.ClosedAt.Height != runtime.ChainHeight() || l.ClosedAt.At != l.Published.At || len(l.Evidence) != 5 || len(l.Signals) != 1 {
		t.Fatal("close history or stamp")
	}
	if AddEvidence(cross(cur), id, "photo", hash, "label") == nil {
		t.Fatal("closed evidence")
	}
}
func TestRenderFeatures(cur realm, t *testing.T) {
	reset()
	testing.SetOriginCaller(seller)
	Publish(cross(cur), "SAMPLE Open", "SAMPLE 1", hash)
	Publish(cross(cur), "SAMPLE Flagged", "SAMPLE 2", hash)
	Publish(cross(cur), "SAMPLE Closed", "SAMPLE 3", hash)
	testing.SetOriginCaller(witness)
	Attest(cross(cur), 2, "flag", "SAMPLE concern")
	Attest(cross(cur), 3, "flag", "SAMPLE concern")
	testing.SetOriginCaller(seller)
	Close(cross(cur), 3)
	for _, s := range []string{"<gno-frame>", "<gno-columns>", "<gno-columns-sep>", "<gno-icon", "<gno-button", "[!WARNING]", "[!TIP]", "exec=\"Publish\"", "./lotattest:sample", "./lotattest:2"} {
		if !strings.Contains(Render(""), s) {
			t.Fatal("board feature missing", s)
		}
	}
	for _, p := range []string{"open", "flagged", "closed"} {
		out := Render(p)
		if !strings.Contains(out, "SAMPLE "+strings.ToUpper(p[:1])+p[1:]) {
			t.Fatal("filter missing", p)
		}
	}
	if strings.Count(Render(""), "<gno-columns-sep>") != 2 || strings.Contains(Render(""), "<gno-columns-sep>\n\n</gno-columns>") || strings.Contains(Render("open"), "<gno-columns-sep>") {
		t.Fatal("board separators")
	}
	if strings.Contains(Render("open"), "SAMPLE Flagged") || strings.Contains(Render("flagged"), "SAMPLE Closed") {
		t.Fatal("filter leaked")
	}
	d := Render("2")
	for _, s := range []string{"name=\"flag\"", "exec=\"Attest\"", "exec=\"AddEvidence\"", "exec=\"Close\"", "<gno-textarea", "SAMPLE concern", "13 Feb 2009, 23:31 UTC", "ht "} {
		if !strings.Contains(d, s) {
			t.Fatal("detail missing", s)
		}
	}
	if strings.Count(d, `<gno-input name="id" value="2" readonly="true" />`) != 3 {
		t.Fatal("detail listing ids")
	}
	for _, option := range []string{`value="support" placeholder="Support"`, `value="flag" placeholder="Flag"`, `value="survey" placeholder="Survey"`, `value="photo" placeholder="Photo"`, `value="title-scan" placeholder="Title scan"`, `value="other" placeholder="Other"`} {
		if !strings.Contains(d, `<gno-input name="kind" type="radio" `+option+` />`) {
			t.Fatal("detail option missing", option)
		}
	}
	if !strings.Contains(d, `<gno-textarea name="note" placeholder="Specific observation" />`) {
		t.Fatal("detail textarea")
	}
	if strings.Contains(Render("3"), "<gno-form") || !strings.Contains(Render("3"), "SAMPLE concern") {
		t.Fatal("closed detail")
	}
	if !strings.Contains(Render("sample"), "[!NOTE]") || !strings.Contains(Render("sample"), "SAMPLE") {
		t.Fatal("sample")
	}
}

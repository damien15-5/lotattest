package lotattest

import (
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

package greet

import (
	"strings"
	"testing"
)

func TestHello(t *testing.T) {
	if got := Hello(" a "); got != "hello a" {
		t.Errorf("Hello = %q", got)
	}
}

func FuzzHello(f *testing.F) {
	f.Add("a")
	f.Fuzz(func(t *testing.T, name string) {
		if got := Hello(name); !strings.HasPrefix(got, "hello ") {
			t.Errorf("Hello(%q) = %q", name, got)
		}
	})
}

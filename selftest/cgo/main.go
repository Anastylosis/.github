// Command cgo is a fixture for go-selftest.yml.
package main

// static int answer(void) { return 42; }
import "C"

import "fmt"

var (
	version = "dev"
	commit  = "none"
	date    = "unknown"
	channel = "source"
)

func main() {
	fmt.Println("cgo", int(C.answer()), version, commit, date, channel)
}

// Command plain is a fixture for go-selftest.yml.
package main

import (
	"fmt"

	"example.test/selftest/selftest/greet"
)

var (
	version = "dev"
	commit  = "none"
	date    = "unknown"
	channel = "source"
)

func main() {
	fmt.Println(greet.Hello("plain"), version, commit, date, channel)
}

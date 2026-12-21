// Package greet is a fixture for go-selftest.yml.
package greet

import "strings"

// Hello greets name, without surrounding space.
func Hello(name string) string {
	return "hello " + strings.TrimSpace(name)
}

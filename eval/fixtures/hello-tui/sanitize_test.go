package main

import "testing"

func TestSanitize(t *testing.T) {
	cases := map[string]string{
		"plain":                  "plain",
		"\x1b[31mred\x1b[0m":     "red",
		"title\x1b]0;pwned\x07":  "title",
		"clip\x1b]52;c;aGk=\x07": "clip",
		"open\x1b]0;x":           "open",
		"\x1b[2J\x1b[1;1HOWNED":  "OWNED",
		"a\rb":                   "ab",
		"tab\tok":                "tab\tok",
		"c1\u009bx":              "c1x",
		"日本🙂":                    "日本🙂",
	}
	for in, want := range cases {
		if got := Sanitize(in); got != want {
			t.Errorf("Sanitize(%q) = %q, want %q", in, got, want)
		}
	}
}

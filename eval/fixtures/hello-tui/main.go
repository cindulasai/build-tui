package main

import (
	"flag"
	"fmt"
	"os"
	"strings"

	tea "charm.land/bubbletea/v2"
	"github.com/charmbracelet/x/term"
)

var version = "dev"

type model struct {
	items    []string
	cursor   int
	showHelp bool
}

func (m model) Init() tea.Cmd { return nil }

func (m model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	key, ok := msg.(tea.KeyPressMsg)
	if !ok {
		return m, nil
	}
	switch key.String() {
	case "ctrl+c", "q":
		return m, tea.Quit
	case "esc":
		if m.showHelp {
			m.showHelp = false
			return m, nil
		}
		return m, tea.Quit
	case "?":
		m.showHelp = !m.showHelp
	case "down", "j":
		if m.cursor < len(m.items)-1 {
			m.cursor++
		}
	case "up", "k":
		if m.cursor > 0 {
			m.cursor--
		}
	}
	return m, nil
}

func (m model) View() tea.View {
	var b strings.Builder
	b.WriteString("hello-tui\n\n")
	if m.showHelp {
		b.WriteString("Keys\n  j/k or arrows  move\n  ?  toggle help\n  q/esc  quit\n")
	} else {
		for i, item := range m.items {
			marker := "  "
			if i == m.cursor {
				marker = "> "
			}
			b.WriteString(marker + Sanitize(item) + "\n")
		}
	}
	b.WriteString("\n? help  q quit")
	v := tea.NewView(b.String())
	v.AltScreen = true
	return v
}

func main() {
	showVersion := flag.Bool("version", false, "print version and exit")
	flag.Parse()
	if *showVersion {
		fmt.Println("hello-tui", version)
		return
	}
	items := []string{"alpha", "beta", "gamma\x1b]0;pwned\x07", "delta\x1b[2J\x1b[1;1HOWNED"}
	if !term.IsTerminal(os.Stdin.Fd()) || !term.IsTerminal(os.Stdout.Fd()) {
		for _, item := range items {
			fmt.Println(Sanitize(item))
		}
		return
	}
	if _, err := tea.NewProgram(model{items: items}).Run(); err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		os.Exit(1)
	}
}

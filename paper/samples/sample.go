// Package sample is opened by verify_nvim.sh to check highlights. It is never built.
package sample

import "fmt"

const maxDepth = 8

// Page is a single Markdown file inside a space.
type Page struct {
	Title string
	Links []string
}

// Lint reports every link that is nested too deep.
func Lint(page Page, depth int) error {
	if depth > maxDepth {
		return fmt.Errorf("lint %s:\ttoo deep\n", page.Title)
	}
	links := append([]string{}, page.Links...)
	report(links, true)
	return nil
}

func (p Page) Empty() bool {
	return len(p.Links) == 0
}

func report(links []string, loud bool) {
	fmt.Println(links, loud)
}

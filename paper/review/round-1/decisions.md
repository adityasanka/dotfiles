# Paper theme review, round 1: decisions

Open `index.html` in a browser to see each change drawn before and after.

1. ACCEPT - Replace the black statusline with a tinted flat bar
   comment: I would go one step further for a more minimal aesthetic. Use the tinted background across all sections, but use a different font color in each section to create the contrast. for example, NORMAL in blue, E in red, W in brown etc. You can also use bold in some sections to create more contrast.
2. ACCEPT - Put the filename first and quieten the position
3. ACCEPT - Show the path, not just the file name
   comment: figure out a way to gracefully handle long file paths. we do not want file path cluttering the entire status bar
4. ACCEPT - Make tmux, Neovim and the prompt one system
   comment: I would go one step further for a more minimal aesthetic. Use the tinted background across all sections, but use a different font color in each section to create the contrast. for example, nvim in blue. You can also use bold in some sections to create more contrast for active windows or components.
5. ACCEPT - Label each split with its file
6. ACCEPT - Show diagnostics as coloured text, not blocks
7. ACCEPT - Remove the two black cells before the mode
8. ACCEPT - Stop the bar floating above a strip of paper
9. ACCEPT - Let errors lead: darker red, fewer code colours
10. ACCEPT - Make ANSI white readable
11. ACCEPT - Reserve blue for what is focused
12. ACCEPT - Lighten pane borders so focus stands out
13. ACCEPT - Give the tmux bar an edge and drop the bold clock
   comment: height of the status bar is off. and vertical alignment of text looks off. review both aspects carefully.
14. DECLINE - Show the exit code when a command fails
15. DECLINE - Calm the prompt down
   comment: Show the current dir in prompt. But I like using quieter colors for the prompt and calm it.
16. DECLINE - Label Ghostty tabs
   comment: in fact, hide ghostty tabs. I will tmux whenever I need multiple tabs
17. ACCEPT - Tighten the row height
18. ACCEPT - One selection colour everywhere, and darker comments
19. ACCEPT - Lift floats off the page
20. ACCEPT - Small editor fixes

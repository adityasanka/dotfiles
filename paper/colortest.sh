#!/bin/sh
# Colour test for the visual check: a full-width coloured row at the top and
# the bottom of the window, the sixteen ANSI colours, text styles and a prompt.
# Usage: paper/colortest.sh [seconds to hold, default 600]
cols=$(tput cols); rows=$(tput lines)
bar() { printf '\033[%s;1H\033[%sm%*s\033[0m' "$1" "$2" "$cols" ''; }
printf '\033[2J\033[H'
bar 1 '48;5;4'
bar "$rows" '48;5;0'
printf '\033[3;1H'
for i in 0 1 2 3 4 5 6 7; do printf '\033[48;5;%sm      \033[0m' "$i"; done; printf '\n'
for i in 8 9 10 11 12 13 14 15; do printf '\033[48;5;%sm      \033[0m' "$i"; done; printf '\n\n'
for i in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do printf '\033[38;5;%sm%2s Paper \033[0m' "$i" "$i"; [ "$i" = 7 ] && printf '\n'; done
printf '\n\n'
printf 'plain  \033[1mbold\033[0m  \033[2mfaint\033[0m  \033[4munderline\033[0m  \033[7m reverse \033[0m  0O 1lI  != => ->\n'
printf '\033[32m+ added line\033[0m\n\033[31m- removed line\033[0m\n\033[38;5;8m# a comment in grey\033[0m\n\n'
printf '\033[1mdotfiles\033[0m \033[90m\357\220\230 paper-theme\033[0m \033[33m!\033[0m\n\033[32m\342\214\230\033[0m '
sleep "${1:-600}"

#!/bin/sh
# ly runs this before drawing. It repaints the console's 16 colours to match
# the lock screen (gtklock/style.css and sway/lock.sh).
[ "$TERM" = "linux" ] || exit 0

i=0
# black red green yellow blue magenta cyan white, then the bright ones
for colour in \
	1a1a1a ee5396 42ff65 c0d4dd 87bce4 ee5396 3ddbd9 c0d4dd \
	9a9a9a ee5396 42ff65 c0d4dd 87bce4 ee5396 3ddbd9 ffffff; do
	printf '\033]P%x%s' "$i" "$colour"
	i=$((i + 1))
done
clear # repaint the background in the new colour

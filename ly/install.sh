#!/bin/sh
# sudo ./install.sh          install the themed ly files (keeps the originals)
# sudo ./install.sh restore  put the originals back
set -e
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
here=$(dirname "$(readlink -f "$0")")
for file in config.ini startup.sh; do
	mode=644
	[ "$file" = startup.sh ] && mode=755
	if [ "$1" = restore ]; then
		install -m "$mode" "/etc/ly/$file.orig" "/etc/ly/$file"
	else
		[ -e "/etc/ly/$file.orig" ] || cp -p "/etc/ly/$file" "/etc/ly/$file.orig"
		install -m "$mode" "$here/$file" "/etc/ly/$file"
	fi
done
echo "Done. ly picks it up after a reboot."

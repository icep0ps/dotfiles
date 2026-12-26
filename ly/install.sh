#!/bin/sh
# sudo ./install.sh          install the themed ly files and console font
# sudo ./install.sh restore  put the originals back
#
# The font applies to every text console and to the boot messages, not only ly.
set -e
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
here=$(dirname "$(readlink -f "$0")")
font=/usr/local/share/kbd/consolefonts/jbmono-24.psfu.gz
vconsole=/etc/vconsole.conf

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

[ -e "$vconsole.orig" ] || cp -p "$vconsole" "$vconsole.orig"
if [ "$1" = restore ]; then
	cp -p "$vconsole.orig" "$vconsole"
else
	install -D -m 644 "$here/jbmono-24.psfu.gz" "$font"
	sed -i '/^FONT=/d' "$vconsole"
	echo "FONT=$font" >>"$vconsole"
fi
mkinitcpio -P # the boot image carries its own copy of the font

echo "Done. Reboot to see it."

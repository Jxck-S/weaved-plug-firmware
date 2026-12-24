# Once slot B is confirmed the bootloader has no fallback from it, so only plug-update, which arms a trial boot, may upgrade.
platform_check_image() {
	[ -e /tmp/plug-update-ok ] && [ "$(fw_printenv -n bootstate 2>/dev/null)" = 3 ] && return 0
	echo "Plain sysupgrade is disabled on this plug: it has no rollback. Use the web page or plug-update." >&2; return 1
}

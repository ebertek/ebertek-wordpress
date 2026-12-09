#!/bin/sh
set -eu

probe="$(cd "$(dirname "$0")/.." && pwd)/wordpress-healthcheck"
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT

cat >"$fixture/cgi-fcgi" <<'FCGI'
#!/bin/sh
test "$REQUEST_METHOD:$SCRIPT_NAME:$SCRIPT_FILENAME:$REQUEST_URI:$*" = \
	'GET:/_fpm_ping:/_fpm_ping:/_fpm_ping:-bind -connect 127.0.0.1:9000' || exit 99

case "$CGI_CASE" in
	implicit-200) printf 'Content-Type: text/plain\r\n\r\npong' ;;
	explicit-200) printf 'sTaTuS: 200 OK\r\nContent-Type: text/plain\r\n\r\npong' ;;
	explicit-502) printf 'Status: 502 Bad Gateway\r\nContent-Type: text/plain\r\n\r\npong' ;;
	invalid-status) printf 'Status: 200x\r\nContent-Type: text/plain\r\n\r\npong' ;;
	duplicate-status) printf 'Status: 200 OK\r\nStatus: 200 OK\r\nContent-Type: text/plain\r\n\r\npong' ;;
	missing-separator) printf 'Content-Type: text/plain\r\npong' ;;
	missing-content-type) printf 'Status: 200 OK\r\n\r\npong' ;;
	malformed-header) printf 'Invalid header\r\nContent-Type: text/plain\r\n\r\npong' ;;
	wrong-body) printf 'Content-Type: text/plain\r\n\r\nping' ;;
	connection-failure)
		printf 'Content-Type: text/plain\r\n\r\npong'
		exit 1
		;;
	*) exit 99 ;;
esac
FCGI
chmod +x "$fixture/cgi-fcgi"

for scenario in implicit-200 explicit-200; do
	if ! PATH="$fixture:$PATH" CGI_CASE="$scenario" "$probe"; then
		echo "Expected the probe to accept $scenario" >&2
		exit 1
	fi
done

for scenario in explicit-502 invalid-status duplicate-status missing-separator \
	missing-content-type malformed-header wrong-body connection-failure; do
	if PATH="$fixture:$PATH" CGI_CASE="$scenario" "$probe"; then
		echo "Expected the probe to reject $scenario" >&2
		exit 1
	fi
done

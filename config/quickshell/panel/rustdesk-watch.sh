#!/bin/bash
# RustDesk watcher for the bar pill. Prints lines for RustDeskModel.qml:
#   id <id> | conn<TAB><who><TAB><time> | peer<TAB><names> | idle
# State comes from the RustDesk --cm process (pgrep), never from log ids or log fields.
# A log line (opened, closed, ipc exit, start --server) is only a wake-up to recheck.
# Nothing runs between wake-ups except one tail -F. Env RD_LOG and RD_PAT are for tests.
log=${RD_LOG:-$HOME/.local/share/logs/RustDesk/server/rustdesk_rCURRENT.log}
pat=${RD_PAT:-'^([^ ]*/)?rustdesk --cm(-no-ui)?$'}

# Titles of windows owned by a --cm process, joined with ", ". The title carries the
# peer name; there is one cm window per session.
names() {
	local pids w p t out=
	pids=" $(pgrep -f "$pat" | tr '\n' ' ')"
	for w in $(xdotool search --name ' - RustDesk$' 2>/dev/null); do
		p=$(xdotool getwindowpid "$w" 2>/dev/null) || continue
		case "$pids" in *" $p "*) ;; *) continue ;; esac
		t=$(xdotool getwindowname "$w" 2>/dev/null)
		out="${out:+$out, }${t% - RustDesk}"
	done
	printf %s "$out"
}

# Print the state the cm process says is true. $1 is the address fallback.
recheck() {
	local pid n since
	if pid=$(pgrep -o -f "$pat"); then
		n=$(names)
		since=$(ps -o lstart= -p "$pid" 2>/dev/null | awk '{print $4}')
		printf 'conn\t%s\t%s\n' "${1:-remote}" "${since:-$(date +%H:%M:%S)}"
		[ -n "$n" ] && printf 'peer\t%s\n' "$n"
	else
		echo idle
	fi
}

echo "id $(rustdesk --get-id 2>/dev/null)"
recheck   # a session already running when the bar starts

# After a closing line the cm may need a moment to exit: wait for it by pid (no polling).
settle_close() {
	local pid
	recheck
	if pid=$(pgrep -o -f "$pat"); then
		timeout 15 tail --pid="$pid" -f /dev/null 2>/dev/null
		recheck
	fi
}

# After an opened line the cm window gets its title after mapping: wait for it, then recheck.
settle_open() {
	timeout 8 xdotool search --sync --name ' - RustDesk$' >/dev/null 2>&1
	recheck "$1"
}

tail --pid=$$ -n0 -F "$log" 2>/dev/null |
	grep --line-buffered -E 'Connection (opened|closed)|ipc to connection manager exit|start --server' |
	while IFS= read -r line; do
		case "$line" in
		*'Connection opened'*)
			ip=$(printf %s "$line" | grep -oE '[0-9]{1,3}(\.[0-9]{1,3}){3}' | head -n1)
			printf 'conn\t%s\t%s\n' "${ip:-remote}" "$(date +%H:%M:%S)"
			settle_open "$ip" & ;;
		*)
			settle_close & ;;
		esac
	done

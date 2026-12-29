#!/usr/bin/env bash
#
# Connect iSCSI targets over two specific Linux interfaces (two paths).
#
# Default paths (interface=portal):
#   hvmbr8=10.10.201.1
#   hvmbr9=10.10.202.1
#
# Targets:
#   iqn.2026-12.com.nightlight:dc1-vmfs01
#   iqn.2026-12.com.nightlight:dc1-vmfs02
#
# Usage:
#   ./iscsi-interface.sh
#   ./iscsi-interface.sh hvmbr8=10.10.201.1 hvmbr9=10.10.202.1
#
# Use multipathd: each LUN appears once per path.

set -Eeuo pipefail

PATHS=("$@")
if (( ${#PATHS[@]} == 0 )); then
    PATHS=(
        "hvmbr8=10.10.201.1"
        "hvmbr9=10.10.202.1"
    )
fi

PORT="3260"

TARGETS=(
    "iqn.2026-12.com.nightlight:dc1-vmfs01"
    "iqn.2026-12.com.nightlight:dc1-vmfs02"
)

FAILURES=0

log() {
    echo "[$(date '+%F %T')] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

warn() {
    log "WARNING: $*"
    FAILURES=$((FAILURES + 1))
}

get_ipv4() {
    ip -4 -o addr show dev "$1" scope global |
        awk 'NR==1 {split($4,a,"/"); print a[1]}'
}

# True if this target already has a session on this interface and portal
has_session() {
    local target="$1" iface="$2" portal="$3"

    { iscsiadm -m session -P 1 2>/dev/null || true; } |
        awk -v t="$target" -v i="$iface" -v p="$portal:$PORT" '
            $1 == "Target:" { target = $2 }
            $1 == "Persistent" && $2 == "Portal:" { split($3, a, ","); portal = a[1] }
            $1 == "Iface" && $2 == "Name:" {
                if (target == t && portal == p && $3 == i) found = 1
            }
            END { exit !found }
        '
}

configure_path() {
    local iface="$1" portal="$2" metric="$3"
    local src_ip route current target

    src_ip=$(get_ipv4 "$iface")
    log "--- $iface ($src_ip) -> $portal:$PORT ---"

    ip link set dev "$iface" up

    # Keep each NIC answering only for its own address
    sysctl -qw "net.ipv4.conf.$iface.arp_ignore=1"
    sysctl -qw "net.ipv4.conf.$iface.arp_announce=2"
    sysctl -qw "net.ipv4.conf.$iface.rp_filter=2"

    # Distinct metrics let both /32 routes to one portal coexist
    ip route replace "$portal/32" dev "$iface" src "$src_ip" metric "$metric" ||
        return 1

    route=$(ip route get "$portal" oif "$iface") || return 1
    echo "$route"
    grep -qw "dev $iface" <<<"$route" || return 1

    if ! iscsiadm -m iface -I "$iface" >/dev/null 2>&1; then
        log "Creating iSCSI interface binding..."
        iscsiadm -m iface -I "$iface" --op=new || return 1
    fi

    # Only update if needed, so reruns don't touch an in-use binding
    current=$(iscsiadm -m iface -I "$iface" |
        awk -F' = ' '$1 == "iface.net_ifacename" {print $2}')

    if [[ "$current" != "$iface" ]]; then
        iscsiadm -m iface -I "$iface" \
            --op=update \
            -n iface.net_ifacename \
            -v "$iface" || return 1
    fi

    log "Discovering targets through $iface..."

    iscsiadm -m discovery \
        -t sendtargets \
        -p "$portal:$PORT" \
        -I "$iface" || return 1

    for target in "${TARGETS[@]}"; do
        if has_session "$target" "$iface" "$portal"; then
            log "$target: already logged in on $iface; skipping."
            continue
        fi

        log "$target: logging in on $iface..."

        iscsiadm -m node \
            -T "$target" \
            -p "$portal:$PORT" \
            -I "$iface" \
            --login ||
            warn "Login failed for $target on $iface"
    done
}

# Require root
[[ $EUID -eq 0 ]] || fail "Run this script as root."

# Require commands
for cmd in iscsiadm ip awk grep sysctl; do
    command -v "$cmd" >/dev/null 2>&1 ||
        fail "Missing command: $cmd"
done

# Validate every path before changing anything
for entry in "${PATHS[@]}"; do
    [[ "$entry" == ?*=?* ]] ||
        fail "Invalid argument '$entry' (expected interface=portal)."

    iface="${entry%%=*}"

    ip link show dev "$iface" >/dev/null 2>&1 ||
        fail "Interface $iface does not exist."

    [[ -n "$(get_ipv4 "$iface")" ]] ||
        fail "$iface has no global IPv4 address."
done

# Configure each path; a failure on one doesn't stop the other
metric=101
for entry in "${PATHS[@]}"; do
    configure_path "${entry%%=*}" "${entry#*=}" "$metric" ||
        warn "Path ${entry%%=*} was not fully configured."
    metric=$((metric + 1))
done

log "Rescanning sessions..."
iscsiadm -m session --rescan || warn "Rescan failed."

log "Active iSCSI sessions (target / portal / interface):"
iscsiadm -m session -P 1 |
    grep -E 'Target:|Current Portal:|Iface Name:|iSCSI Session State:' || true

log "iSCSI TCP connections:"
if command -v ss >/dev/null 2>&1; then
    ss -tnp | grep ":$PORT" || true
fi

log "Multipath status:"
if command -v multipath >/dev/null 2>&1; then
    multipath -ll || true
else
    log "WARNING: multipath is not installed."
fi

(( FAILURES == 0 )) || fail "Finished with $FAILURES failure(s); see warnings above."

log "iSCSI configuration completed on all paths."
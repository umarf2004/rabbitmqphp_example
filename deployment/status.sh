#!/usr/bin/env bash
set -uo pipefail

echo "=========================================="
echo "       IT490 DEPLOYMENT DASHBOARD"
echo "=========================================="
echo "Checked: $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "Repository branch: $(git branch --show-current 2>/dev/null || echo unknown)"
echo

check_vm() {
    local name="$1"
    local target="$2"
    local role="$3"

    echo "------------------------------------------"
    echo "VM: $name"
    echo "SSH: $target"
    echo "------------------------------------------"

    if ! ssh -o BatchMode=yes -o ConnectTimeout=5 "$target" \
        bash -s -- "$role" <<'REMOTE_SCRIPT'
role="$1"
base="$HOME/it490-deployment"

echo "Hostname: $(hostname)"
echo "Deployment directory: $base"

if [[ -d "$base/installed" ]]; then
    versions=$(find "$base/installed" -mindepth 1 -maxdepth 1 -type d \
        -printf '%f\n' | sort -V | paste -sd ', ' -)
    echo "Installed versions: ${versions:-none}"
else
    echo "Installed versions: none"
fi

selected="none"
if [[ -L "$base/current" ]]; then
    target=$(readlink -f "$base/current")
    case "$target" in
        "$base"/installed/*)
            selected="${target##*/}"
            ;;
        *)
            selected="INVALID LINK"
            ;;
    esac
fi

echo "Selected version: $selected"

if [[ "$selected" != "none" && "$selected" != "INVALID LINK" ]]; then
    echo "Selected location: $base/installed/$selected"
fi

if [[ "$role" == "backend" ]]; then
    service="it490-db-listener.service"
    state=$(systemctl is-active "$service" 2>/dev/null || true)
    working_dir=$(systemctl show "$service" \
        -p WorkingDirectory --value 2>/dev/null)
    start_command=$(systemctl show "$service" \
        -p ExecStart --value 2>/dev/null)

    echo "Service: $service"
    echo "Service state: ${state:-unknown}"

    if [[ "$state" == "active" &&
          "$working_dir" == "$base/current" &&
          "$start_command" == *"$base/current/testRabbitMQServer.php"* &&
          "$selected" != "none" &&
          "$selected" != "INVALID LINK" ]]; then
        echo "Deployment status: LIVE ($selected)"
    else
        echo "Deployment status: NOT VERIFIED LIVE"
    fi

elif [[ "$role" == "webserver" ]]; then
    config="/etc/apache2/sites-enabled/001-sample.conf"
    state=$(systemctl is-active apache2 2>/dev/null || true)

    echo "Service: apache2"
    echo "Service state: ${state:-unknown}"

    roots=""
    if [[ -r "$config" ]]; then
        roots=$(awk '$1 == "DocumentRoot" {print $2}' "$config")
    fi

    expected="$base/current/490project"
    root_count=$(printf '%s\n' "$roots" | grep -Fxc "$expected" || true)

    if [[ "$state" == "active" &&
          "$root_count" == "2" &&
          "$selected" != "none" &&
          "$selected" != "INVALID LINK" ]]; then

        http=$(curl -sS --max-time 5 -o /dev/null \
            -w '%{http_code}' \
            -H 'Host: www.490project.com' \
            http://127.0.0.1/ 2>/dev/null || true)

        https=$(curl -k -sS --max-time 5 -o /dev/null \
            -w '%{http_code}' \
            --resolve www.490project.com:443:127.0.0.1 \
            https://www.490project.com/ 2>/dev/null || true)

        echo "HTTP status: ${http:-unavailable}"
        echo "HTTPS status: ${https:-unavailable}"

        if [[ "$http" =~ ^[23][0-9][0-9]$ &&
              "$https" =~ ^[23][0-9][0-9]$ ]]; then
            echo "Deployment status: LIVE ($selected)"
        else
            echo "Deployment status: CONFIGURED, HEALTH CHECK FAILED"
        fi
    else
        echo "Deployment status: NOT VERIFIED LIVE"
    fi
fi

echo "Recent deployment history:"
if [[ -f "$base/deployment-history.log" ]]; then
    tail -n 3 "$base/deployment-history.log"
else
    echo "No deployment history recorded"
fi
REMOTE_SCRIPT
    then
        echo "Deployment status: OFFLINE OR SSH FAILED"
    fi

    echo
}

check_vm "Jalen - RabbitMQ/MySQL Backend" \
    "jalen@100.108.251.73" "backend"

check_vm "Umar - Webserver" \
    "umarf@100.93.94.11" "webserver"

echo "DMZ: NOT YET CONFIGURED"
echo "=========================================="

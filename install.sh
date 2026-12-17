#!/usr/bin/env bash
# Install the helper, the udev rule, the expiry timer and the plasmoid for the current user.
set -euo pipefail
cd "$(dirname "$0")"

install -Dm755 bin/battery-care "$HOME/.local/bin/battery-care"

if compgen -G "/sys/class/power_supply/*/charge_control_end_threshold" >/dev/null; then
    group=wheel
    getent group wheel >/dev/null || group=sudo
    rules=$(mktemp)
    sed "s/@GROUP@/$group/g" system/90-battery-care.rules > "$rules"
    sudo install -Dm644 "$rules" /etc/udev/rules.d/90-battery-care.rules
    rm -f "$rules"
    sudo udevadm control --reload
    sudo udevadm trigger --action=change --subsystem-match=power_supply
else
    echo "This battery has no charge limit: protection stays hidden."
fi

install -Dm644 systemd/battery-care-check.service "$HOME/.config/systemd/user/battery-care-check.service"
install -Dm644 systemd/battery-care-check.timer "$HOME/.config/systemd/user/battery-care-check.timer"
systemctl --user daemon-reload
systemctl --user enable --now battery-care-check.timer

if kpackagetool6 -t Plasma/Applet -s io.github.doctorutsugi.batterycare >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -u package
else
    kpackagetool6 -t Plasma/Applet -i package
fi

echo "Installed. Add \"Battery Care\" to the panel, or restart plasmashell to reload an existing one."

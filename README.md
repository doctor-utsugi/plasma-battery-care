# Battery Care

A Plasma 6 battery widget for Linux laptops, first written for Apple Silicon Macs running
Asahi Linux. It shows the battery level, lets you pick the power profile and has a switch
for battery protection, which stops charging at 80%.

The battery and the charger are found on their own. Protection needs a kernel that
exposes `charge_control_end_threshold` (Asahi, Intel Macs with `applesmc`, ThinkPads and
others); where the battery has none, the switch and the limit settings are hidden.

Turning protection off opens a window that asks how long for: until tomorrow (the
default), until next week, or indefinitely. A user timer turns it back on when the time is up, even if the widget
is not on the panel.

## Pieces

- `bin/battery-care`: helper the widget calls. `battery-care status` prints JSON;
  `protect on`, `protect off day|week|forever`, `profile <name>` and `check` change things.
- `system/90-battery-care.rules`: lets the `wheel` group (`sudo` where there is no
  `wheel`) write
  `charge_control_end_threshold`, so no root prompt is needed.
- `systemd/battery-care-check.timer`: runs `battery-care check` every 5 minutes.
- `package/`: the plasmoid (`io.github.doctorutsugi.batterycare`).

Asahi already stores the last charge limit in `/etc/udev/macsmc-battery.conf` and
restores it at boot. On other machines the helper remembers the limit it applied and puts
it back if the firmware resets it at boot. A limit changed in System Settings is adopted.

To switch to Power Save on unplug, set it in System Settings → Power Management →
On Battery, or:

```bash
kwriteconfig6 --file powerdevilrc --group Battery --group Performance --key PowerProfile power-saver
```

## Install

```bash
./install.sh
```

The gear in the popup opens the settings: the charge limit (60 to 95%; charging starts
again 5 points below it), the default length of a pause, whether the icon shows the number
and the limit mark, and the automatic power profile on battery and on AC.

The limit and the automatic profiles are the same settings System Settings uses: the limit
is the kernel's `charge_control_end_threshold`, and the profiles are PowerDevil's keys in
`powerdevilrc`. The widget reads them each time and keeps no copy of its own. While
protection is paused the kernel reads 100, so the limit to come back to is kept in
`~/.config/battery-care.conf`; if the limit is changed in System Settings, the helper picks
it up there.

"""Waybar helpers for Hyprland, Mako and the Fuzzel power menu."""

import json
import os
import shutil
from pathlib import Path
import subprocess
import sys


NOTIFICATIONS = "org.freedesktop.Notifications"
MAKO = (NOTIFICATIONS, "/fr/emersion/Mako", "fr.emersion.Mako")
DND_MODE = "do-not-disturb"


def emit(**data):
    print(json.dumps(data), flush=True)


def choose(prompt, options):
    result = subprocess.run(
        ["fuzzel", "--dmenu", "--prompt", prompt],
        input="\n".join(options), text=True, capture_output=True
    )
    return result.stdout.strip() if result.returncode == 0 else ""


def power():
    actions = {
        "Suspend": ["systemctl", "suspend"],
        "Log out": ["hyprctl", "dispatch", "hl.dsp.exit()"],
        "Reboot": ["systemctl", "reboot"],
        "Shut down": ["systemctl", "poweroff"],
    }
    action = choose("Power: ", actions)
    if action in actions and choose(f"{action}? ", ["Cancel", "Confirm"]) == "Confirm":
        if action == "Suspend" and subprocess.run(
            ["pgrep", "-x", "-u", str(os.getuid()), "hypridle"], stdout=subprocess.DEVNULL
        ).returncode == 1:
            subprocess.Popen(["hyprlock", "--grace", "0", "--immediate-render"])
        subprocess.run(actions[action], check=True)


def btop():
    app_id = "waybar-btop"
    clients = subprocess.check_output(["hyprctl", "-j", "clients"], text=True)
    for client in json.loads(clients):
        if client["class"] == app_id:
            focus = 'hl.dsp.focus({ window = "class:^waybar-btop$" })'
            subprocess.run(["hyprctl", "dispatch", focus], check=True)
            return
    monitor = "btop" if shutil.which("btop") else "htop"
    subprocess.run(["kitty", "--class", app_id, "-e", monitor], check=True)


def busctl(*args):
    return subprocess.run(
        ["busctl", "--user", "--timeout=2s", *args],
        check=True, text=True, capture_output=True,
    ).stdout


def mako_modes():
    # No icon when another notification daemon owns the D-Bus name (e.g. Plasma).
    try:
        result = busctl("--json=short", "get-property", *MAKO, "Modes")
        return json.loads(result)["data"]
    except subprocess.CalledProcessError:
        return None


def dnd():
    modes = mako_modes()
    if modes is None:
        emit(text="")
        return
    active = DND_MODE in modes
    emit(
        text="󰂛",
        tooltip="Notifications silenced (click to resume)" if active else
                "Notifications on (click to silence)",
        **{"class": "active" if active else "inactive"},
    )


def toggle_dnd():
    modes = mako_modes()
    if modes is not None:
        if DND_MODE in modes:
            modes.remove(DND_MODE)
        else:
            modes.append(DND_MODE)
        busctl("call", *MAKO, "SetModes", "as", str(len(modes)), *modes)


def battery():
    lines = []
    for supply in sorted(Path("/sys/class/power_supply").iterdir()):
        try:
            if (supply / "type").read_text().strip() != "Battery":
                continue
            capacity = (supply / "capacity").read_text().strip()
            status = (supply / "status").read_text().strip()
        except OSError:
            continue
        lines.append(f"{supply.name}: {capacity}% ({status})")
    if lines:
        busctl(
            "call", NOTIFICATIONS, "/org/freedesktop/Notifications", NOTIFICATIONS,
            "Notify", "susssasa{sv}i", "Waybar", "0", "battery", "Battery status",
            "\n".join(lines), "0", "1", "urgency", "y", "0", "5000",
        )


if __name__ == "__main__":
    {
        "power": power, "btop": btop,
        "dnd": dnd, "toggle-dnd": toggle_dnd, "battery": battery,
    }[sys.argv[1]]()

#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
CONFIG="$HOME/.config/i3/config"
BACKUP_DIR="$HOME/.config/i3/backups"
PICOM_DIR="$HOME/.config/picom"

if [[ "$#" -gt 0 ]]; then
  if [[ "$1" == "--remove-gnome" ]]; then
    exec bash "$ROOT_DIR/remove-gnome.sh"
  fi
fi

if [[ "$(id -u)" -eq 0 ]]; then
  echo "[!] Run as your normal user, not with sudo."
  exit 1
fi
if [[ ! -r /etc/os-release ]]; then
  echo "[!] Cannot identify this Linux distribution."
  exit 1
fi
. /etc/os-release
if [[ "$ID" != "kali" ]] && ! grep -qi debian /etc/os-release; then
  echo "[!] Designed for Kali Linux / Debian-based systems."
  exit 1
fi
for cmd in sudo apt-get python3; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "[!] Missing: $cmd"; exit 1; }
done

echo "=============================================="
echo " SR-JAGGU i3 Ultimate Setup"
echo " Lightweight • Safe • Kali Linux"
echo "=============================================="

echo "[1/6] Installing required packages (no full upgrade)..."
sudo apt-get update
sudo apt-get install -y i3-wm i3status i3lock xss-lock xorg rofi picom dunst feh xfce4-terminal thunar network-manager-applet autotiling

echo "[2/6] Checking display manager and network..."
if ! dpkg-query -s gdm3 2>/dev/null | grep -q '^Status: install ok installed$'; then
  echo "[!] GDM3 is not installed. Stop; no display manager will be changed."
  exit 1
fi
if ! systemctl is-active --quiet NetworkManager; then
  echo "[!] NetworkManager is not active. Fix networking before continuing."
  exit 1
fi
if [[ ! -f /usr/share/xsessions/i3.desktop ]]; then
  echo "[!] i3 login session file not found."
  exit 1
fi

echo "[3/6] Backing up your current i3 config..."
mkdir -p "$BACKUP_DIR" "$PICOM_DIR" "$(dirname "$CONFIG")"
if [[ -f "$CONFIG" ]]; then
  backup="$BACKUP_DIR/config.$(date +%Y%m%d-%H%M%S).bak"
  cp -a "$CONFIG" "$backup"
  echo "[+] Backup saved: $backup"
else
  cat > "$CONFIG" <<'I3CONFIG'
set $mod Mod1
font pango:monospace 10
floating_modifier $mod
bindsym $mod+Return exec xfce4-terminal
bindsym $mod+d exec rofi -show drun
bindsym $mod+Shift+q kill
bindsym $mod+Shift+e exec "i3-nagbar -t warning -m 'Exit i3?' -B 'Yes' 'i3-msg exit'"
bindsym $mod+f fullscreen toggle
bindsym $mod+Shift+r restart
bindsym $mod+Shift+c reload
bindsym $mod+h focus left
bindsym $mod+j focus down
bindsym $mod+k focus up
bindsym $mod+l focus right
bindsym $mod+Shift+h move left
bindsym $mod+Shift+j move down
bindsym $mod+Shift+k move up
bindsym $mod+Shift+l move right
bar {
    status_command i3status
}
I3CONFIG
fi

echo "[4/6] Removing duplicate keybindings..."
python3 - "$CONFIG" <<'PY'
from pathlib import Path
import re, sys
path = Path(sys.argv[1])
lines = path.read_text(encoding="utf-8").splitlines()
variables = {}
for line in lines:
    m = re.match(r"^\s*set\s+(\$\w+)\s+(\S+)", line)
    if m:
        variables[m.group(1)] = m.group(2)
pattern = re.compile(r"^\s*bindsym(?:\s+--[\w-]+)*\s+(\S+)\s+")
seen, remove = set(), set()
for index in range(len(lines) - 1, -1, -1):
    match = pattern.match(lines[index])
    if not match:
        continue
    key = match.group(1)
    for variable, value in variables.items():
        key = key.replace(variable, value)
    key = key.lower()
    if key in seen:
        remove.add(index)
    else:
        seen.add(key)
if remove:
    lines = [line for index, line in enumerate(lines) if index not in remove]
    path.write_text("\n".join(lines).rstrip() + "\n", encoding="utf-8")
print("Removed", len(remove), "duplicate binding line(s).")
PY

echo "[5/6] Configuring lightweight desktop startup..."
cat > "$PICOM_DIR/picom.conf" <<'PICOM'
backend = "xrender";
vsync = false;
shadow = false;
fading = true;
fade-in-step = 0.03;
fade-out-step = 0.03;
detect-client-opacity = true;
PICOM

python3 - "$CONFIG" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
begin, end = "# BEGIN SR-JAGGU i3 startup", "# END SR-JAGGU i3 startup"
if begin in text and end in text:
    before, rest = text.split(begin, 1)
    _, after = rest.split(end, 1)
    text = before.rstrip() + "\n" + after.lstrip("\n")
commands = [
    ("picom", "exec --no-startup-id picom --config ~/.config/picom/picom.conf"),
    ("nm-applet", "exec --no-startup-id nm-applet"),
    ("dunst", "exec --no-startup-id dunst"),
    ("autotiling", "exec --no-startup-id autotiling"),
    ("xss-lock", "exec --no-startup-id xss-lock --transfer-sleep-lock -- i3lock --nofork"),
]
block = [begin]
for token, line in commands:
    if token not in text:
        block.append(line)
block.append(end)
path.write_text(text.rstrip() + "\n\n" + "\n".join(block) + "\n", encoding="utf-8")
PY

echo "[6/6] Validating i3 configuration..."
if ! i3 -C -c "$CONFIG"; then
  echo "[!] Validation failed. Restore a backup from: $BACKUP_DIR"
  exit 1
fi

echo
echo "[+] Setup completed successfully."
echo "    GNOME was NOT removed; GDM3 and NetworkManager remain."
echo "    Docker and Kali tools were not modified."
echo "    apt autoremove was NOT run."
echo
echo "NEXT: Log out, select the i3 session, then test Wi-Fi, terminal,"
echo "Rofi and your Kali tools. Only after successful testing run:"
echo "  bash install.sh --remove-gnome"
echo "Config backups: $BACKUP_DIR"

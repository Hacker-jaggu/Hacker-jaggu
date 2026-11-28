#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$(id -u)" -eq 0 ]]; then
  echo "[!] Run as your normal user, not with sudo."
  exit 1
fi
echo "SR-JAGGU GNOME removal safety check"

if ! pgrep -x i3 >/dev/null 2>&1; then
  echo "[!] i3 is not running. Log in to the i3 desktop first."
  exit 1
fi
session_type="$(printenv XDG_SESSION_TYPE || true)"
if [[ "$session_type" != "x11" ]]; then
  echo "[!] Current session is not X11. Refusing to remove GNOME."
  exit 1
fi
if ! dpkg-query -s gdm3 2>/dev/null | grep -q '^Status: install ok installed$'; then
  echo "[!] GDM3 is not installed. Refusing to continue."
  exit 1
fi
if ! systemctl is-active --quiet NetworkManager; then
  echo "[!] NetworkManager is not active. Refusing to continue."
  exit 1
fi

targets="kali-desktop-gnome gnome-shell gnome-session gnome-session-bin gnome-session-common gnome-control-center gnome-terminal gnome-tweaks gnome-software"
installed=""
for pkg in $targets; do
  if dpkg-query -s "$pkg" 2>/dev/null | grep -q '^Status: install ok installed$'; then
    installed="$installed $pkg"
  fi
done
if [[ -z "$installed" ]]; then
  echo "[+] Selected GNOME packages are not installed. Nothing to do."
  exit 0
fi

echo "Packages selected:$installed"
echo "[*] Simulating APT removal; no changes have been made..."
simulation="$(sudo apt-get -s purge $installed)"
unexpected="$(printf '%s\n' "$simulation" | awk '$1 == "Remv" {print $2}' | while read -r pkg; do
  case " $installed " in
    *" $pkg "*) ;;
    *) echo "$pkg" ;;
  esac
done)"

if [[ -n "$unexpected" ]]; then
  echo "[!] APT wants to remove additional packages. Safety stop:"
  printf '%s\n' "$unexpected"
  echo "Nothing was removed. Review the APT plan manually."
  exit 1
fi

echo
echo "Safety checks passed. Only the selected GNOME packages will be purged."
echo "GDM3, i3, NetworkManager, Docker and Kali tools are protected."
echo "No autoremove will be run."
read -r -p "Type REMOVE-GNOME to continue: " answer
if [[ "$answer" != "REMOVE-GNOME" ]]; then
  echo "Cancelled. No changes made."
  exit 0
fi

sudo apt-get purge -y $installed

if ! dpkg-query -s gdm3 2>/dev/null | grep -q '^Status: install ok installed$'; then
  echo "[!] WARNING: GDM3 check failed. Do not reboot; inspect package state."
  exit 1
fi
if ! systemctl is-active --quiet NetworkManager; then
  echo "[!] WARNING: NetworkManager is not active."
  exit 1
fi
echo "[+] Selected GNOME packages removed. GDM3 and NetworkManager remain."
echo "[+] No autoremove was run. Reboot when ready."

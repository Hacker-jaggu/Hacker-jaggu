# SR-JAGGU i3 Ultimate Setup

A conservative i3 desktop setup helper for Kali Linux on low-resource laptops.

## One-command setup

\`\`\`bash
git clone https://github.com/Hacker-jaggu/Hacker-jaggu.git
cd Hacker-jaggu
bash install.sh
\`\`\`

The installer installs only the required i3 packages, backs up your current config, removes duplicate i3 keybindings (including aliases such as \`$mod\` and \`Mod1\`), configures lightweight Xrender Picom, Rofi, Dunst, NetworkManager tray, autotiling and screen locking, then validates the config.

It does not run a full system upgrade, remove GNOME, change GDM3/NetworkManager, touch Docker/Kali tools, or run \`apt autoremove\`.

## First login

1. Log out of GNOME.
2. At the login screen choose the **i3** session.
3. Log in and test Wi-Fi, terminal, Rofi, browser and your Kali tools.
4. Keep GNOME until i3 has been tested successfully.

## Optional GNOME removal

Only after logging into the i3 X11 session and confirming everything works:

\`\`\`bash
bash install.sh --remove-gnome
\`\`\`

The helper checks that i3 is running, the session is X11, GDM3 is installed and NetworkManager is active. It simulates APT first and aborts if APT proposes removing anything beyond the explicitly selected GNOME packages. It asks for the exact confirmation phrase before purging. It does not remove GDM3 and does not run autoremove.

## Restore config

Backups are stored in \`~/.config/i3/backups/\`. Copy a chosen backup to \`~/.config/i3/config\`, then reload i3 with **Alt+Shift+C**.

Designed for Kali/Debian systems, X11 i3 and older Intel graphics. Picom uses Xrender and disables shadows for lower resource usage.

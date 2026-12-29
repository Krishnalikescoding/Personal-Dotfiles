#!/usr/bin/env bash
# Forces dark mode system-wide: GNOME/GTK apps, Qt apps, and the
# portal-based dark-mode signal most modern apps (Firefox, VS Code,
# Electron apps) read automatically.
set -euo pipefail

# GTK / GNOME (covers Nautilus, gedit, most GTK3/4 apps, and Firefox's
# "system theme" setting)
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || \
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'

# Qt apps: use qt6ct/qt5ct if installed, else fall back to env var only
if command -v qt6ct >/dev/null 2>&1 || command -v qt5ct >/dev/null 2>&1; then
    mkdir -p ~/.config/qt6ct ~/.config/qt5ct
    for f in ~/.config/qt6ct/qt6ct.conf ~/.config/qt5ct/qt5ct.conf; do
        mkdir -p "$(dirname "$f")"
        if [ -f "$f" ]; then
            grep -q "^style=" "$f" && sed -i 's/^style=.*/style=Fusion/' "$f" || echo "style=Fusion" >> "$f"
        else
            printf '[Appearance]\nstyle=Fusion\n' > "$f"
        fi
    done
fi

# Env vars that tell Qt/GTK apps to prefer dark mode even without qt6ct
grep -q '^export QT_QPA_PLATFORMTHEME=' ~/.bashrc 2>/dev/null || \
    echo 'export QT_QPA_PLATFORMTHEME=qt6ct' >> ~/.bashrc
grep -q '^export GTK_THEME=' ~/.bashrc 2>/dev/null || \
    echo 'export GTK_THEME=Adwaita:dark' >> ~/.bashrc

echo "Dark mode set. Log out/in (or reboot) for GTK_THEME/QT_QPA_PLATFORMTHEME"
echo "to apply to newly-launched apps. gsettings changes apply immediately."

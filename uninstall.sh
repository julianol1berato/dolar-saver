#!/bin/sh
# Remove o screensaver Dolar Saver do usuario atual.
# Pede sudo (ou a janela do pkexec) para apagar o tema do diretorio de sistema.
set -u

systemctl --user disable --now dolar-saver.timer 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/dolar-saver.service" \
      "$HOME/.config/systemd/user/dolar-saver.timer"
systemctl --user daemon-reload 2>/dev/null || true

# se o tema estiver em uso, volta o xfce4-screensaver ao padrao (tela preta)
if xfconf-query -c xfce4-screensaver -p /saver/themes/list 2>/dev/null | grep -qx screensavers-dolar-saver; then
    xfconf-query -c xfce4-screensaver -p /saver/themes/list -r
    xfconf-query -c xfce4-screensaver -p /saver/mode -r
fi

rm -f "$HOME/.local/bin/dolar-saver" "$HOME/.local/bin/dolar-saver-fetch"
rm -f "$HOME/.local/share/applications/screensavers/dolar-saver.desktop"
rm -f "$HOME/.local/share/xscreensaver/config/dolar-saver.xml"
rmdir "$HOME/.local/share/xscreensaver/config" "$HOME/.local/share/xscreensaver" 2>/dev/null || true
rm -rf "$HOME/.cache/dolar-saver"

for dir in /usr/libexec/xfce4-screensaver /usr/lib/xfce4-screensaver \
           /usr/lib/x86_64-linux-gnu/xfce4-screensaver /usr/lib64/xfce4-screensaver; do
    if [ -e "$dir/dolar-saver" ]; then
        if [ -t 0 ] || ! command -v pkexec >/dev/null 2>&1; then
            sudo rm -f "$dir/dolar-saver"
        else
            pkexec rm -f "$dir/dolar-saver"
        fi
    fi
done

echo "Removido. Se voce fixou uma cidade, ela continua em ~/.config/dolar-saver/cidade."

#!/bin/sh
# Instala o screensaver Dolar Saver para o usuario atual.
# Pede sudo em um unico passo: o xfce4-screensaver so executa temas que estejam
# no diretorio de temas do sistema (ex.: /usr/libexec/xfce4-screensaver). Um Exec= fora
# deles e descartado em silencio e a tela fica preta.
set -eu

cd "$(dirname "$0")"

BINDIR="$HOME/.local/bin"
# o diretorio de temas muda conforme a distribuicao; vale o que tem os temas padrao
SAVERDIR=""
for dir in /usr/libexec/xfce4-screensaver /usr/lib/xfce4-screensaver \
           /usr/lib/x86_64-linux-gnu/xfce4-screensaver /usr/lib64/xfce4-screensaver; do
    if [ -x "$dir/floaters" ]; then
        SAVERDIR="$dir"
        break
    fi
done
if [ -z "$SAVERDIR" ]; then
    echo "erro: nao achei o diretorio de temas do xfce4-screensaver; ele esta instalado?" >&2
    exit 1
fi
DESKTOPDIR="$HOME/.local/share/applications/screensavers"
XMLDIR="$HOME/.local/share/xscreensaver/config"
UNITDIR="$HOME/.config/systemd/user"

echo "1/5 Compilando"
make

# instalacao anterior, de quando o programa se chamava gcloud-dolar: leva a
# cidade fixada para o caminho novo e apaga o resto
if [ -e "$UNITDIR/gcloud-dolar.timer" ] || [ -e "$BINDIR/gcloud-dolar" ] || [ -d "$HOME/.config/gcloud-dolar" ]; then
    echo "Migrando a instalacao antiga (gcloud-dolar)"
    systemctl --user disable --now gcloud-dolar.timer 2>/dev/null || true
    rm -f "$UNITDIR/gcloud-dolar.service" "$UNITDIR/gcloud-dolar.timer"
    rm -f "$BINDIR/gcloud-dolar" "$BINDIR/gcloud-dolar-fetch" "$DESKTOPDIR/gcloud-dolar.desktop"
    rm -rf "$HOME/.cache/gcloud-dolar"
    if [ -f "$HOME/.config/gcloud-dolar/cidade" ] && [ ! -e "$HOME/.config/dolar-saver/cidade" ]; then
        mkdir -p "$HOME/.config/dolar-saver"
        mv "$HOME/.config/gcloud-dolar/cidade" "$HOME/.config/dolar-saver/cidade"
    fi
    rmdir "$HOME/.config/gcloud-dolar" 2>/dev/null || true
fi

echo "2/5 Instalando programas em $BINDIR"
mkdir -p "$BINDIR" "$DESKTOPDIR" "$XMLDIR" "$UNITDIR"
install -m 755 dolar-saver "$BINDIR/dolar-saver"
install -m 755 dolar-saver-fetch.py "$BINDIR/dolar-saver-fetch"

echo "3/5 Registrando o tema no xfce4-screensaver (pede sudo para copiar em $SAVERDIR)"
# sem terminal (ex.: rodando de dentro de outro programa) o sudo nao consegue
# pedir a senha; nesse caso usa a janela grafica do pkexec
# o mesmo passo apaga o tema antigo (gcloud-dolar), se houver
COPIAR='install -m 755 "$1" "$2/dolar-saver" && rm -f "$2/gcloud-dolar"'
if [ -t 0 ] || ! command -v pkexec >/dev/null 2>&1; then
    sudo sh -c "$COPIAR" sh "$PWD/dolar-saver" "$SAVERDIR"
else
    pkexec sh -c "$COPIAR" sh "$PWD/dolar-saver" "$SAVERDIR"
fi
sed "s|@SAVERDIR@|$SAVERDIR|g" dolar-saver.desktop.in > "$DESKTOPDIR/dolar-saver.desktop"
# sem este .xml o botao "Configurar..." das preferencias quebra (bug do xfce4-screensaver 4.20.1)
install -m 644 dolar-saver.xml "$XMLDIR/dolar-saver.xml"

echo "4/5 Ativando a atualizacao a cada 30 minutos"
install -m 644 systemd/dolar-saver.service "$UNITDIR/dolar-saver.service"
install -m 644 systemd/dolar-saver.timer "$UNITDIR/dolar-saver.timer"
systemctl --user daemon-reload
systemctl --user enable --now dolar-saver.timer
systemctl --user start dolar-saver.service || echo "aviso: a primeira coleta falhou; veja: journalctl --user -u dolar-saver.service"

echo "5/5 Aplicando o tema"
# modo 2 = um unico tema; o id e o nome do .desktop com o prefixo "screensavers-"
CANAL=xfce4-screensaver
if xfconf-query -c "$CANAL" -p /saver/themes/list -n -a -t string -s screensavers-dolar-saver &&
   xfconf-query -c "$CANAL" -p /saver/mode -n -t int -s 2; then
    echo "Dolar Saver agora e o protetor de tela."
    if [ "$(xfconf-query -c "$CANAL" -p /saver/enabled 2>/dev/null)" = "false" ]; then
        echo "aviso: o protetor de tela esta desligado; ligue em: xfce4-screensaver-preferences"
    fi
else
    echo "aviso: nao consegui aplicar; escolha 'Dolar Saver' em: xfce4-screensaver-preferences" >&2
fi

echo
echo "Pronto. Teste em janela:  $BINDIR/dolar-saver"

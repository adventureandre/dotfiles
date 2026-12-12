#!/usr/bin/env bash
# Restaura configs e projetos do S3 em um PC novo. Rode depois do install.sh.
# Não sobrescreve o que já existe e não liga o backup automático sozinho.
#
#   ./restore.sh                  mostra os PCs com backup e pergunta qual usar
#   ./restore.sh --de NOME-DO-PC  restaura de configs/pcs/NOME-DO-PC/
#   ./restore.sh --ativar-backup  liga o backup automático (após restaurar)
set -euo pipefail
umask 077

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
BUCKET="adv-bucket-01"
REGION="us-east-1"
# Acesso ao S3 sem depender do rclone.conf: a credencial vem do login da AWS
S3=":s3,provider=AWS,env_auth=true,region=$REGION:$BUCKET"
ADV_DIR="${ADV_DIR:-$HOME/Projetos/ADV}"
TMP="$HOME/restore-configs"
STATE="$HOME/.local/state/adv"
PREFIXO=""
export PATH="$HOME/.local/bin:/home/linuxbrew/.linuxbrew/bin:$PATH"

log()  { echo -e "\033[0;32m[+]\033[0m $1"; }
warn() { echo -e "\033[1;33m[!]\033[0m $1"; }

case "${1:-}" in
    --ativar-backup)
        [ -f "$STATE/restaurado" ] || { warn "Restaure primeiro: ./restore.sh"; exit 1; }
        systemctl --user daemon-reload
        systemctl --user enable --now adv-backup.timer
        log "Backup automático ligado (a cada 1 hora)"
        exit 0 ;;
    --de) PREFIXO="configs/pcs/${2:?informe o nome do PC}" ;;
    "") ;;
    *) warn "Opção desconhecida: $1"; exit 1 ;;
esac

for c in aws rclone git; do
    command -v "$c" >/dev/null || { warn "Falta '$c'. Rode ./install.sh antes."; exit 1; }
done

# 1. Login
if ! aws sts get-caller-identity >/dev/null 2>&1; then
    log "Entrando na AWS pelo navegador..."
    aws login --region "$REGION"
fi

# 2. Escolher de qual PC vêm as configs
if [ -z "$PREFIXO" ]; then
    mapfile -t PCS < <(rclone lsf "$S3/configs/pcs" --dirs-only 2>/dev/null | sed 's#/$##')
    [ ${#PCS[@]} -gt 0 ] || { warn "Nenhum backup em configs/pcs/"; exit 1; }
    if [ ${#PCS[@]} -eq 1 ]; then
        PC="${PCS[0]}"
    else
        echo "De qual PC restaurar as configs?"
        select PC in "${PCS[@]}"; do [ -n "$PC" ] && break; done </dev/tty
    fi
    PREFIXO="configs/pcs/$PC"
fi

# 2b. Baixar configs para uma pasta separada
log "Baixando configs de $PREFIXO/..."
mkdir -p "$TMP"
rclone copy "$S3/$PREFIXO" "$TMP" --exclude "/pcs/**" --fast-list
[ -f "$TMP/rclone/rclone.conf" ] || { warn "rclone.conf não encontrado em $PREFIXO/"; exit 1; }

# 3. Colocar no lugar, sem sobrescrever
copiar() { # copiar <pasta do backup> <destino> [opções do tar]
    local src="$TMP/$1" dest="$2"; shift 2
    [ -d "$src" ] || return 0
    mkdir -p "$dest"
    tar -C "$src" "$@" -cf - . | tar -C "$dest" --skip-old-files -xf -
    log "Restaurado: $dest"
}
# authorized_keys fica de fora: daria acesso a este PC para outras máquinas
copiar ssh     "$HOME/.ssh" --exclude=./authorized_keys
copiar gh      "$HOME/.config/gh"
copiar zed     "$HOME/.config/zed" --exclude='*.bak'
copiar rclone  "$HOME/.config/rclone" --exclude='*.bak'
# Atuin: as versões novas usam ~/.atuin/data e criam uma chave própria no primeiro
# uso. Sem a chave do backup, o login funciona mas o histórico não sincroniza.
if [ -f "$TMP/atuin/key" ]; then
    ATUIN_KEY="$HOME/.atuin/data/key"
    mkdir -p "$(dirname "$ATUIN_KEY")"
    if [ ! -f "$ATUIN_KEY" ]; then
        cp "$TMP/atuin/key" "$ATUIN_KEY"
    elif ! cmp -s "$TMP/atuin/key" "$ATUIN_KEY"; then
        cp -a "$HOME/.atuin/data" "$HOME/.atuin/data.antes-$(date +%Y%m%d%H%M%S)"
        atuin store rekey "$(cat "$TMP/atuin/key")" >/dev/null || warn "Falha ao trocar a chave do Atuin"
    fi
    log "Chave do Atuin restaurada"
fi
copiar dbeaver "$HOME/.local/share/DBeaverData" --exclude='*.lock' --exclude='*.log'
# settings*.json fica de fora: são permissões de cada máquina
copiar claude  "$HOME/.claude" --exclude='./settings*.json' --exclude=./plugins --exclude=./skills/.trash
chmod 700 "$HOME/.ssh"
find "$HOME/.ssh" -type f ! -name '*.pub' -exec chmod 600 {} +

# Thunderbird (snap do Ubuntu): só se ainda não houver perfil
TB="$HOME/snap/thunderbird/common/.thunderbird"
if [ -f "$TMP/thunderbird/prefs.js" ] && [ ! -e "$TB/profiles.ini" ]; then
    copiar thunderbird "$TB/restaurado"
    sed -i -E "s#/home/[^\"]*\.thunderbird/[^/\"]+#$TB/restaurado#g" "$TB/restaurado/prefs.js"
    printf '[Profile0]\nName=default\nIsRelative=1\nPath=restaurado\nDefault=1\n\n[General]\nStartWithLastProfile=1\nVersion=2\n' > "$TB/profiles.ini"
elif [ -f "$TMP/thunderbird/prefs.js" ]; then
    warn "Thunderbird já tem perfil — não mexi. Backup em $TMP/thunderbird"
fi

# 3b. O Claude guarda as memórias pelo caminho do projeto: adapta do PC antigo
ADV_ANTIGO="${ADV_ANTIGO:-/dados/Projetos/ADV}"
slug() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }
if [ "$ADV_ANTIGO" != "$ADV_DIR" ]; then
    de="$(slug "$(dirname "$ADV_ANTIGO")")"; para="$(slug "$(dirname "$ADV_DIR")")"
    for d in "$HOME/.claude/projects/$de"*; do
        [ -d "$d" ] || continue
        novo="$HOME/.claude/projects/$para${d#"$HOME/.claude/projects/$de"}"
        [ -e "$novo" ] || mv "$d" "$novo"
    done
    [ ! -f "$HOME/.claude/CLAUDE.md" ] || sed -i "s#$ADV_ANTIGO#$ADV_DIR#g" "$HOME/.claude/CLAUDE.md"
fi

# 4. Projetos
umask 022
mkdir -p "$ADV_DIR"
log "Baixando projetos para $ADV_DIR..."
rclone copy "$S3" "$ADV_DIR" --exclude '/configs/**' --exclude '/projetos/**' --ignore-existing \
    --fast-list --transfers 32 --checkers 32 --progress --stats-one-line
# Projetos que ficam ao lado da ADV (ex.: BIOS)
log "Baixando os demais projetos..."
rclone copy "$S3/projetos" "$(dirname "$ADV_DIR")" --ignore-existing \
    --fast-list --transfers 32 --checkers 32 --progress --stats-one-line
# O S3 não guarda pastas vazias, e o Git exige que estas existam
find "$(dirname "$ADV_DIR")" -type d -name .git -prune -print0 | while IFS= read -r -d '' g; do
    mkdir -p "$g/refs/heads" "$g/refs/tags" "$g/objects/info" "$g/objects/pack"
done

# 5. Backup: instala, mas não liga
mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user" "$STATE"
ln -sfn "$DOTFILES_DIR/bin/adv-backup" "$HOME/.local/bin/adv-backup"
for u in adv-backup.service adv-backup.timer; do
    ln -sfn "$DOTFILES_DIR/systemd/$u" "$HOME/.config/systemd/user/$u"
done
date -Is > "$STATE/restaurado"

echo
log "Restauração concluída. Falta:"
echo "    atuin login && atuin sync -f  (abre o navegador; deixe a chave em branco)"
echo "    gh auth login"
echo "    sudo tailscale up"
echo "    Syncthing: systemctl --user enable --now syncthing, e conecte em http://127.0.0.1:8384"
echo "    adv-backup --dry-run          (simula o backup)"
echo "    ./restore.sh --ativar-backup  (liga o backup automático)"

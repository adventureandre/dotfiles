#!/bin/bash

set -e

if [ "$EUID" -eq 0 ]; then
    echo "Não rode este script com sudo. Rode como seu usuário normal."
    exit 1
fi

echo "========================================="
echo "  Instalando dotfiles - André Luiz"
echo "========================================="

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[+]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

# Detecta execução remota (curl | bash) e clona o repo se necessário
REPO_URL="https://github.com/adventureandre/dotfiles.git"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"

if [ ! -f "$(dirname "$0")/install.sh" ] || [ ! -f "$(dirname "$0")/.zshrc" ]; then
    log "Execução remota detectada — clonando repositório..."
    if ! command -v git &>/dev/null; then
        log "Instalando git..."
        sudo apt update && sudo apt install -y git
    fi
    if [ -d "$DOTFILES_DIR/.git" ]; then
        log "Repo já existe em $DOTFILES_DIR — atualizando..."
        git -C "$DOTFILES_DIR" pull --ff-only || warn "Falha no pull — usando estado atual"
    else
        git clone "$REPO_URL" "$DOTFILES_DIR"
    fi
    log "Re-executando install.sh a partir de $DOTFILES_DIR..."
    exec bash "$DOTFILES_DIR/install.sh" "$@"
fi

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

# 1. Instalar Zsh
if ! command -v zsh &>/dev/null; then
    log "Instalando Zsh..."
    sudo apt update && sudo apt install -y zsh
fi

# 1b. Definir Zsh como shell padrão. Usa sudo porque ele deixa errar a senha e
#     tentar de novo; o chsh sozinho desiste no primeiro erro. Consulta o passwd
#     porque $SHELL só muda depois de sair da sessão e entrar de novo.
ZSH_BIN="$(command -v zsh)"
if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$ZSH_BIN" ]; then
    log "Mudando shell padrão para zsh..."
    if sudo chsh -s "$ZSH_BIN" "$USER"; then
        warn "Saia da sessão e entre de novo para o zsh valer"
    else
        warn "Falha ao mudar shell. Rode manualmente: sudo chsh -s $ZSH_BIN $USER"
    fi
else
    log "Zsh já é o shell padrão"
fi

# 2. Instalar Oh My Zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    log "Instalando Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
else
    log "Oh My Zsh já instalado"
fi

# 3. Instalar Powerlevel10k
if [ ! -d "$HOME/.oh-my-zsh/custom/themes/powerlevel10k" ]; then
    log "Instalando Powerlevel10k..."
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"
else
    log "Powerlevel10k já instalado"
fi

# 4. Instalar plugins do Zsh
ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"

if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
    log "Instalando zsh-autosuggestions..."
    git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
else
    log "zsh-autosuggestions já instalado"
fi

if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
    log "Instalando zsh-syntax-highlighting..."
    git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
else
    log "zsh-syntax-highlighting já instalado"
fi

# 5. Instalar pacotes apt
# A partir do Ubuntu 26.04 as ferramentas Rust abaixo estão no repositório oficial
# em versões equivalentes às do brew — não vale mais compilar/baixar via brew.
# O pacote kubectx já inclui o kubens (não precisa mais baixar do GitHub).
log "Instalando pacotes apt..."
sudo apt update && sudo apt install -y \
    git \
    curl \
    zsh \
    neovim \
    kubectx \
    bat \
    btop \
    eza \
    fd-find \
    git-delta \
    rclone \
    ripgrep \
    syncthing \
    tealdeer \
    zoxide

# 5b. O Debian/Ubuntu renomeia dois binários para evitar conflito de nomes:
#     bat -> batcat  e  fd -> fdfind. Recria os nomes canônicos em ~/.local/bin
#     para que os aliases do .zshrc funcionem igual ao brew.
mkdir -p "$HOME/.local/bin"
link_apt_binary() {
    local canonical="$1" actual="$2"
    if command -v "$canonical" &>/dev/null; then
        log "$canonical já disponível"
    elif command -v "$actual" &>/dev/null; then
        ln -sf "$(command -v "$actual")" "$HOME/.local/bin/$canonical"
        log "Symlink: $canonical -> $actual"
    fi
}
link_apt_binary bat batcat
link_apt_binary fd fdfind

# 6. Instalar Homebrew
if ! command -v brew &>/dev/null; then
    log "Instalando Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
else
    log "Homebrew já instalado"
fi

# 7. Instalar ferramentas via Brew
# Só o que o apt do Ubuntu 26.04 não tem, ou tem defasado demais:
#   - kubernetes-cli / lazydocker / nvm / pnpm : não existem no apt
#   - gh      : apt tem 2.46, brew tem 2.97
#   - fzf     : apt tem 0.67, brew tem 0.74
#   - lazygit : apt tem 0.57, brew tem 0.64
#   - atuin   : versão precisa bater entre as máquinas por causa do sync
#   - awscli  : precisa ser recente por causa do `aws login`
log "Instalando ferramentas via Brew..."
brew install \
    atuin \
    awscli \
    fzf \
    gh \
    kubernetes-cli \
    lazydocker \
    lazygit \
    nvm \
    pnpm

# 7b. pay-respects (corretor de comandos que substituiu o thefuck, arquivado
#     pelo autor). Não está no apt nem no brew — instalador oficial põe em
#     ~/.local/bin, que já está no PATH do .zshrc.
if ! command -v pay-respects &>/dev/null; then
    log "Instalando pay-respects..."
    curl -sSfL https://raw.githubusercontent.com/iffse/pay-respects/main/install.sh \
        | sh -s -- --bin-dir "$HOME/.local/bin" \
        || warn "Falha ao instalar pay-respects"
else
    log "pay-respects já instalado"
fi

# 8. Linkar dotfiles
log "Linkando dotfiles..."

link_file() {
    local src="$1"
    local dest="$2"
    # Se já é o symlink correto, pula
    if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
        log "Já linkado: $dest"
        return
    fi
    # Faz backup de arquivo real ou symlink antigo
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        warn "Backup: $dest -> ${dest}.bak"
        mv "$dest" "${dest}.bak"
    fi
    mkdir -p "$(dirname "$dest")"
    ln -sf "$src" "$dest"
    log "Linkado: $dest"
}

link_file "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
link_file "$DOTFILES_DIR/.p10k.zsh" "$HOME/.p10k.zsh"
link_file "$DOTFILES_DIR/.gitconfig" "$HOME/.gitconfig"
link_file "$DOTFILES_DIR/atuin/config.toml" "$HOME/.config/atuin/config.toml"
# NÃO linkar .claude/settings.json: o diretório .claude/ é gitignorado
# (config por máquina), então o alvo nunca existe num clone novo e o link
# ficava quebrado — além de mandar o settings.json real pra .bak.

# 8b. SDKMAN (Java) — o .zshrc carrega no fim
if [ ! -d "$HOME/.sdkman" ]; then
    log "Instalando SDKMAN..."
    curl -s "https://get.sdkman.io?rcupdate=false" | bash || warn "Falha ao instalar SDKMAN"
else
    log "SDKMAN já instalado"
fi

# 8b-2. Java 25 e Maven (SDKMAN). Subshell porque o SDKMAN não convive com "set -e"
if [ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]; then
    (
        set +e
        export SDKMAN_DIR="$HOME/.sdkman"
        . "$SDKMAN_DIR/bin/sdkman-init.sh"
        if [ ! -e "$SDKMAN_DIR/candidates/java/current" ]; then
            log "Instalando Java 25..."
            sdk install java 25.0.5.1+2-tem </dev/null
        fi
        if [ ! -e "$SDKMAN_DIR/candidates/maven/current" ]; then
            log "Instalando Maven..."
            sdk install maven 3.10.0 </dev/null
        fi
    ) || warn "Falha ao instalar Java/Maven pelo SDKMAN"
fi

# 8b-3. Node 24 (nvm)
NVM_SH="$(brew --prefix nvm 2>/dev/null)/nvm.sh"
if [ -s "$NVM_SH" ]; then
    mkdir -p "$HOME/.nvm"
    (
        set +e
        export NVM_DIR="$HOME/.nvm"
        . "$NVM_SH" --no-use
        nvm ls 24 >/dev/null 2>&1 || nvm install 24
        nvm alias default 24 >/dev/null
    ) || warn "Falha ao instalar o Node pelo nvm"
fi

# 8c. Bun
if [ ! -d "$HOME/.bun" ]; then
    log "Instalando Bun..."
    curl -fsSL https://bun.sh/install | bash || warn "Falha ao instalar Bun"
else
    log "Bun já instalado"
fi

# 9. Tailscale (apt oficial — no Linux a fórmula brew só entrega o CLI, sem daemon)
install_tailscale() {
    if [ ! -f /etc/os-release ]; then
        warn "Sem /etc/os-release — pulando Tailscale"
        return 0
    fi
    # shellcheck disable=SC1091
    . /etc/os-release
    local distro="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
    if [ -z "$distro" ]; then
        warn "Não consegui detectar codename do Ubuntu — pulando Tailscale"
        return 0
    fi

    # Conserta source renomeada pelo do-release-upgrade (mesmo se já instalado)
    if [ -f "/etc/apt/sources.list.d/tailscale.list.distUpgrade" ] \
       && [ ! -f "/etc/apt/sources.list.d/tailscale.list" ]; then
        warn "Restaurando source do Tailscale (renomeada pelo do-release-upgrade)"
        sudo mv /etc/apt/sources.list.d/tailscale.list.distUpgrade \
                /etc/apt/sources.list.d/tailscale.list || \
            warn "Falha ao renomear source do Tailscale — não bloqueia"
    fi

    if command -v tailscale &>/dev/null; then
        log "Tailscale já instalado"
        return 0
    fi

    log "Instalando Tailscale para Ubuntu ${distro}..."
    if curl -fsSL "https://pkgs.tailscale.com/stable/ubuntu/${distro}.noarmor.gpg" \
        | sudo tee /usr/share/keyrings/tailscale-archive-keyring.gpg >/dev/null \
       && curl -fsSL "https://pkgs.tailscale.com/stable/ubuntu/${distro}.tailscale-keyring.list" \
        | sudo tee /etc/apt/sources.list.d/tailscale.list >/dev/null \
       && sudo apt update \
       && sudo apt install -y tailscale; then
        sudo systemctl enable --now tailscaled || true
        warn "Para autenticar: sudo tailscale up"
    else
        warn "Falha ao instalar Tailscale — siga manual em https://tailscale.com/download/linux"
    fi
}
install_tailscale

# 10. Flatpak + Flathub
# O gnome-software em deb é o que dá suporte a flatpak na interface (o App Center
# padrão do Ubuntu é snap e não lista flatpaks). Só instala a parte gráfica se a
# máquina tiver desktop — num servidor isso arrastaria o GNOME inteiro à toa.
install_flatpak() {
    if ! command -v flatpak &>/dev/null; then
        log "Instalando Flatpak..."
        sudo apt install -y flatpak || { warn "Falha ao instalar flatpak"; return 0; }
    else
        log "Flatpak já instalado"
    fi

    if command -v gnome-shell &>/dev/null || [ -n "${XDG_CURRENT_DESKTOP:-}" ]; then
        log "Desktop detectado — instalando gnome-software + plugin flatpak..."
        sudo apt install -y gnome-software gnome-software-plugin-flatpak || \
            warn "Falha ao instalar gnome-software — o flatpak via CLI continua valendo"
    else
        log "Sem desktop — pulando gnome-software (flatpak CLI já serve)"
    fi

    # remote-add sem --user mexe na instalação de sistema, então precisa de sudo;
    # sem ele o polkit tentaria abrir um prompt gráfico e falharia no script.
    if sudo flatpak remote-add --if-not-exists flathub \
        https://flathub.org/repo/flathub.flatpakrepo; then
        log "Flathub configurado"
        warn "Flatpaks só aparecem na interface após reiniciar a sessão."
    else
        warn "Falha ao adicionar o Flathub"
    fi
}
install_flatpak

# 10b. DBeaver (deb oficial) — só em máquina com desktop
if ! command -v gnome-shell &>/dev/null && [ -z "${XDG_CURRENT_DESKTOP:-}" ]; then
    log "Sem desktop — pulando DBeaver"
elif command -v dbeaver-ce &>/dev/null; then
    log "DBeaver já instalado"
else
    log "Instalando DBeaver..."
    DBEAVER_TMP="$(mktemp -d)"
    chmod 755 "$DBEAVER_TMP"
    if curl -fsSL -o "$DBEAVER_TMP/dbeaver.deb" https://dbeaver.io/files/dbeaver-ce_latest_amd64.deb; then
        sudo apt install -y "$DBEAVER_TMP/dbeaver.deb" || warn "Falha ao instalar DBeaver"
    else
        warn "Falha ao baixar DBeaver"
    fi
    rm -rf "$DBEAVER_TMP"
fi

# 11. Atuin: o login vem depois do restore.sh, que traz a chave do histórico
if command -v atuin &>/dev/null; then
    warn "Atuin: rode ./restore.sh ANTES do login — ele restaura a chave do histórico."
    warn "  Depois: atuin login (abre o navegador; deixe a chave em branco) e atuin sync -f"
    warn "  Nunca use --reset-store: apaga todo o histórico sincronizado."
fi

echo ""
echo "========================================="
echo "  Instalação concluída!"
echo "  Reinicie o terminal ou rode: source ~/.zshrc"
echo "========================================="

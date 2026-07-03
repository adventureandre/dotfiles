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

# 1b. Definir Zsh como shell padrão (não falha se chsh exigir senha em SSH)
if [ "$(basename "${SHELL:-}")" != "zsh" ]; then
    log "Mudando shell padrão para zsh..."
    chsh -s "$(which zsh)" || warn "Falha ao mudar shell. Rode manualmente: chsh -s $(which zsh)"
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
log "Instalando pacotes apt..."
sudo apt update && sudo apt install -y \
    git \
    curl \
    zsh \
    neovim \
    kubectx

# 5b. Instalar kubens (pacote kubectx do Ubuntu não inclui kubens)
if ! command -v kubens &>/dev/null; then
    log "Instalando kubens..."
    mkdir -p "$HOME/.local/bin"
    KUBENS_VERSION="v0.11.0"
    ARCH="$(uname -m)"
    case "$ARCH" in
        x86_64)  KUBENS_ARCH="x86_64" ;;
        aarch64) KUBENS_ARCH="arm64" ;;
        armv7l)  KUBENS_ARCH="armv7" ;;
        *) warn "Arquitetura $ARCH não suportada para kubens"; KUBENS_ARCH="" ;;
    esac
    if [ -n "$KUBENS_ARCH" ]; then
        curl -sSL "https://github.com/ahmetb/kubectx/releases/download/${KUBENS_VERSION}/kubens_${KUBENS_VERSION}_linux_${KUBENS_ARCH}.tar.gz" \
            -o /tmp/kubens.tar.gz
        tar xzf /tmp/kubens.tar.gz -C "$HOME/.local/bin" kubens
        chmod +x "$HOME/.local/bin/kubens"
        rm -f /tmp/kubens.tar.gz
    fi
else
    log "kubens já instalado"
fi

# 6. Instalar Homebrew
if ! command -v brew &>/dev/null; then
    log "Instalando Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
else
    log "Homebrew já instalado"
fi

# 7. Instalar ferramentas via Brew
log "Instalando ferramentas via Brew..."
brew install \
    atuin \
    bat \
    btop \
    eza \
    fd \
    fzf \
    gh \
    git-delta \
    kubernetes-cli \
    lazydocker \
    lazygit \
    nvm \
    pnpm \
    ripgrep \
    thefuck \
    tldr \
    zoxide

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
link_file "$DOTFILES_DIR/.claude/settings.json" "$HOME/.claude/settings.json"

# 8b. Diretórios de config Docker por contexto (usados pela função docker() no .zshrc)
for dir in "$HOME/.docker-adventure" "$HOME/.docker-sigep"; do
    if [ ! -f "$dir/config.json" ]; then
        log "Criando $dir/config.json"
        mkdir -p "$dir"
        echo '{"auths":{}}' > "$dir/config.json"
    else
        log "$dir/config.json já existe"
    fi
done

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

# 10. Atuin (login se já tiver conta)
if command -v atuin &>/dev/null; then
    warn "Atuin: NÃO use apenas 'atuin login' — isso gera uma chave NOVA e quebra o sync."
    warn "  1) Numa máquina que já sincroniza, rode: atuin key   (copie a frase)"
    warn "  2) Aqui, logue JÁ com a chave:"
    warn "       atuin login -u <usuario> -p <senha> -k \"<a frase da chave>\""
    warn "  Se já logou sem a chave, corrija com: atuin store rekey \"<a frase da chave>\""
    warn "  (guarde a chave num gerenciador de senhas — ela NÃO deve ir pro dotfiles público)"
fi

echo ""
echo "========================================="
echo "  Instalação concluída!"
echo "  Reinicie o terminal ou rode: source ~/.zshrc"
echo "========================================="

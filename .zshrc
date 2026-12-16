# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Homebrew (deve vir antes dos PATHs customizados)
if [ -x "/home/linuxbrew/.linuxbrew/bin/brew" ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Caminho do Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"

# Tema Powerlevel10k
ZSH_THEME="powerlevel10k/powerlevel10k"

# Plugins
plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
  extract
  docker
  docker-compose
  npm
  node
  bun
  sudo
  history
  colored-man-pages
  kubectl
  kubectx
)

# Carrega o Oh My Zsh
source $ZSH/oh-my-zsh.sh

# Carrega Powerlevel10k se existir
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Configuração do autosuggestions
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=8"
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_USE_ASYNC=true

# Nota: a seta ↑ é ligada ao atuin (veja o init lá embaixo), que sobrescreve
# qualquer bindkey definido aqui em cima. Para voltar à busca por prefixo do
# zsh, troque o init por 'atuin init zsh --disable-up-arrow' e reponha:
#   bindkey '^[[A' history-search-backward
#   bindkey '^[[B' history-search-forward

# Editor padrão
export EDITOR='nvim'
export VISUAL='nvim'

# Linguagem
export LANG=pt_BR.UTF-8

# Bun
export BUN_INSTALL="$HOME/.bun"
[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"

# PATH customizado (consolidado, sem duplicações)
export PATH="$HOME/.local/bin:$BUN_INSTALL/bin:$PATH"

# NVM
export NVM_DIR="$HOME/.nvm"
[ -s "/home/linuxbrew/.linuxbrew/opt/nvm/nvm.sh" ] && \. "/home/linuxbrew/.linuxbrew/opt/nvm/nvm.sh"  # This loads nvm
[ -s "/home/linuxbrew/.linuxbrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/home/linuxbrew/.linuxbrew/opt/nvm/etc/bash_completion.d/nvm"  # This loads nvm bash_completion

# --- Ferramentas turbinadas ---

# pay-respects - corretor de comandos (alias 'fuck' mantido por costume)
command -v pay-respects &>/dev/null && eval "$(pay-respects zsh --alias fuck)"

# fzf - busca fuzzy (Ctrl+T = arquivos, Alt+C = diretórios)
# Vem ANTES do atuin de propósito: o fzf também liga o Ctrl+R ao histórico local,
# e quem carrega por último vence. Queremos o Ctrl+R no atuin (histórico
# sincronizado entre máquinas), então o atuin precisa vir depois.
command -v fzf &>/dev/null && eval "$(fzf --zsh)"

# atuin - histórico de comandos sincronizado (Ctrl+R e seta ↑)
command -v atuin &>/dev/null && eval "$(atuin init zsh)"

# zoxide - cd inteligente (use "z pasta" em vez de "cd /caminho/longo/pasta")
command -v zoxide &>/dev/null && eval "$(zoxide init zsh)"

# Aliases kubectl (fallback caso o plugin do oh-my-zsh não carregue)
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgs='kubectl get svc'
alias kgd='kubectl get deployments'
alias kgn='kubectl get nodes'
alias kga='kubectl get all'

# Aliases úteis
alias ls="eza --group-directories-first"
alias ll="eza -la --group-directories-first --git"
alias lt="eza --tree --level=2"
alias cat="bat --style=auto"
alias find="fd"

# Claude Code — duas contas, mesmo contexto (CLAUDE.md, memória, settings, projetos)
# ~/.claude-smr aponta via symlink para ~/.claude; só o login (.credentials.json) é separado
alias claude-andre='env -u CLAUDE_CONFIG_DIR claude'
alias claude-smr='CLAUDE_CONFIG_DIR="$HOME/.claude-smr" claude'

# Android SDK: o Expo e o Gradle acham o emulador e o adb por aqui
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools"

# Emulador do Android (aparelho virtual "android16"); solta do terminal
alias android='"$HOME/Android/Sdk/emulator/emulator" -avd android16 -gpu host -no-metrics >/dev/null 2>&1 &!'

# SDKMAN (Java): precisa ficar no fim do arquivo.
# Ele usa o find de verdade; o alias find=fd quebra o carregamento, então sai e volta.
export SDKMAN_DIR="$HOME/.sdkman"
if [[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]]; then
  unalias find 2>/dev/null
  source "$HOME/.sdkman/bin/sdkman-init.sh"
  alias find="fd"
fi

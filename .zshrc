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

# Java: usa o JDK mais recente encontrado em ~/.jdks (não fixa a versão, que muda
# a cada atualização do Microsoft OpenJDK). Silencioso se não houver nenhum.
# (N/n) = nullglob + só diretórios + ordenação numérica; sem isso o zsh aborta
# com "no matches found" quando ~/.jdks está vazio.
_jdks=("$HOME"/.jdks/*(N/n))
(( ${#_jdks} )) && export JAVA_HOME="${_jdks[-1]}"
unset _jdks

# Bun
export BUN_INSTALL="$HOME/.bun"
[ -s "$BUN_INSTALL/_bun" ] && source "$BUN_INSTALL/_bun"

# PATH customizado (consolidado, sem duplicações)
export PATH="$HOME/bin:$HOME/.local/bin:${JAVA_HOME:+$JAVA_HOME/bin:}$BUN_INSTALL/bin:$PATH"

# NVM
export NVM_DIR="$HOME/.nvm"
[ -s "/home/linuxbrew/.linuxbrew/opt/nvm/nvm.sh" ] && \. "/home/linuxbrew/.linuxbrew/opt/nvm/nvm.sh"  # This loads nvm
[ -s "/home/linuxbrew/.linuxbrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/home/linuxbrew/.linuxbrew/opt/nvm/etc/bash_completion.d/nvm"  # This loads nvm bash_completion

# --- Ferramentas turbinadas ---

# pay-respects - corretor de comandos (substitui thefuck, que foi deprecado)
# Mantém o alias 'fuck' por muscle memory
if command -v pay-respects &>/dev/null; then
  eval "$(pay-respects zsh --alias fuck)"
elif command -v thefuck &>/dev/null; then
  eval "$(thefuck --alias)"
fi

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

# Projeto public-management (Sigep) — o legado precisa de JDK 11.
# Localiza qualquer JDK 11 em ~/.jdks em vez de fixar o patch, e avisa se faltar
# em vez de falhar com erro obscuro do Maven.
_legado_run() {
  local -a jdks
  jdks=("$HOME"/.jdks/*11*(N/n))
  if (( ! ${#jdks} )); then
    echo "legado: nenhum JDK 11 encontrado em ~/.jdks" >&2
    return 1
  fi
  local jdk="${jdks[-1]}"
  JAVA_HOME="$jdk" PATH="$jdk/bin:$PATH" mvn -s .m2/settings.xml "$@"
}

legado()       { _legado_run jetty:run -P jetty; }
legado-clean() { _legado_run clean install -DskipTests; }

# Docker: cada contexto usa seu próprio config (login do Hub separado por contexto)
# - contexto "adventure" -> usuário adventureandre  (~/.docker-adventure)
# - contexto "sigep"     -> usuário sigep2          (~/.docker-sigep)
# - qualquer outro       -> config padrão           (~/.docker)
docker() {
  local ctx
  ctx=$(command docker context show 2>/dev/null)
  case "$ctx" in
    adventure) DOCKER_CONFIG="$HOME/.docker-adventure" command docker "$@" ;;
    sigep)     DOCKER_CONFIG="$HOME/.docker-sigep"     command docker "$@" ;;
    *)         command docker "$@" ;;
  esac
}

# bun completions
[ -s "/home/adv-pc/.bun/_bun" ] && source "/home/adv-pc/.bun/_bun"

# Monitoramento Sigep — deixa o comando `sigep` funcionar de qualquer pasta
export PATH="$PATH:/home/adv-pc/Projetos/Sigep/Monitoramento"

# Android SDK (emulador via command-line tools, sem Android Studio)
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator"

# Claude Code — duas contas, mesmo contexto (CLAUDE.md, memória, settings, projetos)
# ~/.claude-smr aponta via symlink para ~/.claude; só o login (.credentials.json) é separado
alias claude-andre='env -u CLAUDE_CONFIG_DIR claude'
alias claude-smr='CLAUDE_CONFIG_DIR="$HOME/.claude-smr" claude'

# Dotfiles — André Luiz

Configuração pessoal de shell e ferramentas de linha de comando para Ubuntu/Debian.

## Instalação remota (one-liner)

```bash
curl -sSL https://raw.githubusercontent.com/adventureandre/dotfiles/main/install.sh | bash
```

O script detecta execução remota, instala `git` se necessário, clona o repositório em `~/dotfiles` e se re-executa de lá.

> Não rode com `sudo`. O script pede a senha quando precisa.

## Instalação manual

```bash
git clone https://github.com/adventureandre/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

## O que é instalado

### Shell
- **Zsh** definido como shell padrão
- **Oh My Zsh**
- **Powerlevel10k** (tema)
- Plugins: `zsh-autosuggestions`, `zsh-syntax-highlighting`

### Pacotes via apt
`git`, `curl`, `zsh`, `neovim`, `kubectx`

### kubens
Baixado direto do GitHub (o pacote `kubectx` do Ubuntu não inclui o binário `kubens`). Instalado em `~/.local/bin`.

### Homebrew + ferramentas
| Ferramenta | Função |
|---|---|
| `atuin` | histórico de shell sincronizado |
| `bat` | `cat` com syntax highlight |
| `btop` | monitor de recursos |
| `eza` | substituto do `ls` |
| `fd` | substituto do `find` |
| `fzf` | fuzzy finder |
| `gh` | GitHub CLI |
| `git-delta` | diff colorido |
| `kubernetes-cli` | `kubectl` |
| `lazydocker` | TUI pro Docker |
| `lazygit` | TUI pro Git |
| `nvm` | gerenciador de versões do Node |
| `pnpm` | gerenciador de pacotes Node |
| `ripgrep` | `grep` rápido |
| `thefuck` | corrige comando anterior |
| `tldr` | man pages resumidas |
| `zoxide` | `cd` inteligente |

### Tailscale
Instalado via repositório APT oficial (a fórmula do brew no Linux só entrega o CLI, sem o daemon). Após instalar, autentique com:

```bash
sudo tailscale up
```

## Arquivos linkados

O script cria symlinks de `~/dotfiles/*` para o `$HOME`. Arquivos existentes são movidos para `*.bak` antes do link.

| Origem | Destino |
|---|---|
| `.zshrc` | `~/.zshrc` |
| `.p10k.zsh` | `~/.p10k.zsh` |
| `.gitconfig` | `~/.gitconfig` |
| `.claude/settings.json` | `~/.claude/settings.json` |

## Pós-instalação

```bash
source ~/.zshrc      # ou abra um novo terminal
atuin login          # opcional, sincroniza histórico
sudo tailscale up    # se for usar Tailscale
```

## Idempotência

O script pode ser rodado várias vezes sem efeitos colaterais — cada etapa verifica se já está instalada antes de prosseguir.

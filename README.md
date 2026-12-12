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
A partir do Ubuntu 26.04 a maior parte das ferramentas Rust está no repositório oficial em versões equivalentes às do brew, então vêm do apt:

| Ferramenta | Função |
|---|---|
| `git`, `curl`, `zsh`, `neovim` | básico |
| `kubectx` | troca de contexto/namespace (já inclui o `kubens`) |
| `bat` | `cat` com syntax highlight |
| `btop` | monitor de recursos |
| `eza` | substituto do `ls` |
| `fd-find` | substituto do `find` |
| `git-delta` | diff colorido |
| `rclone` | cópia de arquivos com a nuvem (S3 etc.) |
| `ripgrep` | `grep` rápido |
| `syncthing` | pastas de projetos iguais entre os PCs |
| `tealdeer` | man pages resumidas (`tldr` em Rust) |
| `zoxide` | `cd` inteligente |

> O Debian renomeia dois binários para evitar conflito: `bat` vira `batcat` e `fd` vira `fdfind`. O script recria os nomes canônicos como symlinks em `~/.local/bin`.

### Homebrew + ferramentas
Só o que o apt não tem ou tem defasado demais:

| Ferramenta | Função | Por que não vem do apt |
|---|---|---|
| `kubernetes-cli` | `kubectl` | não existe no apt |
| `lazydocker` | TUI pro Docker | não existe no apt |
| `nvm` | gerenciador de versões do Node | não existe no apt |
| `pnpm` | gerenciador de pacotes Node | não existe no apt |
| `gh` | GitHub CLI | apt tem 2.46, brew tem 2.97 |
| `fzf` | fuzzy finder | apt tem 0.67, brew tem 0.74 |
| `lazygit` | TUI pro Git | apt tem 0.57, brew tem 0.64 |
| `atuin` | histórico de shell sincronizado | versão precisa bater entre as máquinas por causa do sync |
| `awscli` | AWS CLI | precisa ser recente por causa do `aws login` |

### pay-respects
Corretor de comandos (o `thefuck` foi arquivado pelo autor). Não está no apt nem no brew — instalado pelo script oficial em `~/.local/bin`. O alias `fuck` é mantido por muscle memory.

### Flatpak + Flathub
`flatpak` mais o repositório Flathub (system-wide). Em máquinas com desktop também instala `gnome-software` e `gnome-software-plugin-flatpak` — o App Center padrão do Ubuntu é snap e não lista flatpaks. Em servidor essa parte gráfica é pulada.

> Flatpaks só aparecem na interface depois de reiniciar a sessão.

### SDKMAN e Bun
Instalados pelos scripts oficiais. O SDKMAN instala o Java 25 (Temurin) e o Maven; o `nvm` instala o Node 24. O `.zshrc` carrega o SDKMAN no fim do arquivo.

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
| `atuin/config.toml` | `~/.config/atuin/config.toml` |

> `~/.claude/settings.json` **não** é linkado: o diretório `.claude/` é gitignorado (config por máquina), então o alvo não existiria num clone novo.

## Pós-instalação

```bash
source ~/.zshrc      # ou abra um novo terminal
atuin login && atuin sync -f   # depois do restore.sh; deixe a chave em branco
sudo tailscale up    # se for usar Tailscale
```

### DBeaver
Instalado pelo `.deb` oficial, só em máquinas com desktop. As conexões vêm do `restore.sh`.

## Restaurar configs e projetos (S3)

Os segredos ficam num bucket privado; aqui ficam só os scripts.

```bash
./restore.sh                  # login na AWS, configs e projetos
adv-backup --dry-run          # simula o backup
./restore.sh --ativar-backup  # liga o backup automático (a cada 1 hora)
```

- O `restore.sh` não sobrescreve o que já existe (a chave do Atuin é trocada, com cópia da anterior).
- Configs: SSH, GitHub CLI, Zed, rclone, Atuin, DBeaver, Thunderbird e Claude Code.
- Syncthing: o pareamento com o outro PC é manual, em `http://127.0.0.1:8384`.
- O `adv-backup` só roda depois da restauração e nunca apaga projetos da nuvem.
- As configs de cada PC ficam em `configs/pcs/<nome-do-pc>/`. Para restaurar de um deles: `./restore.sh --de <nome-do-pc>`.

## Idempotência

O script pode ser rodado várias vezes sem efeitos colaterais — cada etapa verifica se já está instalada antes de prosseguir.

# dotfiles

Meu setup de desenvolvimento no **Fedora (GNOME)**: ferramentas de dev, terminal **kitty** personalizado e integração com o gerenciador de arquivos.

## Instalação

```bash
git clone https://github.com/SrWalkerB/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh all
```

Depois, **saia e entre de novo na sessão** (para o grupo `docker` e o shell valerem).

Cada etapa pode rodar sozinha e pode ser repetida sem problema:

| Etapa | O que faz | sudo |
|---|---|---|
| `system` | Docker CE + compose/buildx, gcc, kitty, zsh, nautilus-python, AppIndicator | sim |
| `docker-desktop` | Docker Desktop (RPM oficial) | sim |
| `tools` | nvm + Node LTS, Rust (rustup), Go (última versão), Android SDK + emulador + AVD, Android Studio | não |
| `fonts` | JetBrains Mono Nerd Font | não |
| `kitty` | linka a config do kitty e o wrapper de título | não |
| `nautilus` | "Open in Kitty" no clique direito do Arquivos | não |
| `shell` | carrega `shell/env.sh` no `~/.bashrc` e `~/.zshrc` | não |

Etapas de `tools` também rodam separadas: `nvm`, `rust`, `go`, `android`, `android-studio`.

```bash
./install.sh kitty fonts     # só o terminal
./install.sh tools           # só as ferramentas de dev
```

As configs são **symlinks** para este repositório: editar `~/.config/kitty/kitty.conf` edita o arquivo do repo. Se já existir um arquivo no destino, ele é salvo como `*.bak.<timestamp>`.

## O que vem

### Ferramentas de dev
- **Node.js** via [nvm](https://github.com/nvm-sh/nvm) (LTS como padrão)
- **Rust** via [rustup](https://rustup.rs)
- **Go** em `~/.local/go`
- **Android SDK** em `~/Android/Sdk` com emulador e o AVD `Pixel_9_API_36` (Android 16, Google Play)
  - abrir: `emulator -avd Pixel_9_API_36`
- **Android Studio** (última versão estável, hash conferido) em `~/.local/share/android-studio`, no menu de apps e no comando `studio` — usa o mesmo SDK
- **Docker CE** do repositório oficial e **Docker Desktop** (o ícone na barra do GNOME usa a extensão AppIndicator)

Variáveis de ambiente ficam em [`shell/env.sh`](shell/env.sh) (funciona em bash e zsh).

### kitty
Tema **Catppuccin Mocha**, fonte **JetBrains Mono Nerd Font**, padding, leve transparência, cursor com rastro, abas powerline e layout de **splits**.

| Atalho | Ação |
|---|---|
| `ctrl+shift+d` | dividir lado a lado |
| `ctrl+shift+-` | dividir em cima/embaixo |
| `ctrl+shift+enter` | dividir no lado mais longo |
| `alt+setas` | mudar de painel |
| `alt+shift+setas` | mover painel |
| `ctrl+alt+setas` | redimensionar |
| `ctrl+shift+z` | zoom no painel (liga/desliga) |
| `ctrl+shift+w` | fechar painel |
| `ctrl+shift+t` / `ctrl+1…5` | nova aba / ir para aba |
| `ctrl+=` / `ctrl+-` / `ctrl+0` | fonte maior / menor / padrão |
| `ctrl+shift+F5` | recarregar config |

Trocar o tema: `kitty +kitten themes`.

**Barra de título sem texto:** no GNOME o kitty desenha a própria barra de título. O wrapper [`bin/kitty`](bin/kitty) (linkado em `~/.local/bin/kitty`) abre o kitty com `--title " "`, deixando a barra limpa — os títulos das abas continuam normais. Para desfazer, apague `~/.local/bin/kitty`.

### Gerenciador de arquivos (Nautilus)
- Extensão [nautilus-open-any-terminal](https://github.com/Stunkymonkey/nautilus-open-any-terminal) (versão fixa, hash conferido) configurada para o kitty:
  - **Open in Kitty** (clique direito numa pasta) e **Open Kitty Here** (fundo da janela)
  - `Ctrl+Alt+T` dentro do Arquivos
- Script alternativo em **Scripts → Abrir no Kitty**

Depois de instalar: `nautilus -q` e abra o Arquivos de novo.

## Estrutura

```
install.sh                 # instalador por etapas
shell/env.sh               # PATH e variáveis (Go, Rust, Android, nvm)
kitty/kitty.conf           # config do kitty
kitty/current-theme.conf   # tema Catppuccin Mocha
bin/kitty                  # wrapper: barra de título sem texto
nautilus/scripts/          # script "Abrir no Kitty"
```

# Variáveis de ambiente das ferramentas de dev (bash e zsh).
# Carregado pelo ~/.bashrc e ~/.zshrc:  source ~/dotfiles/shell/env.sh

_path_prepend() { case ":$PATH:" in *":$1:"*) ;; *) PATH="$1:$PATH" ;; esac; }

# ~/.local/bin (wrappers, gh, etc.)
_path_prepend "$HOME/.local/bin"

# Go
_path_prepend "$HOME/go/bin"
_path_prepend "$HOME/.local/go/bin"

# Rust
[ -s "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# Android SDK
export ANDROID_HOME="$HOME/Android/Sdk"
_path_prepend "$ANDROID_HOME/emulator"
_path_prepend "$ANDROID_HOME/platform-tools"
_path_prepend "$ANDROID_HOME/cmdline-tools/latest/bin"

export PATH
unset -f _path_prepend

# nvm (Node.js)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -n "$BASH_VERSION" ] && [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"

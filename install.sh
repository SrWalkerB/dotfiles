#!/usr/bin/env bash
# dotfiles — setup do ambiente de dev no Fedora (GNOME)
# Uso: ./install.sh [all|system|tools|fonts|kitty|nautilus|shell]...
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

ANDROID_IMAGE="system-images;android-36;google_apis_playstore;x86_64"
ANDROID_PLATFORM="platforms;android-36"
AVD_NAME="Pixel_9_API_36"
AVD_DEVICE="pixel_9"

NAOT_VERSION="0.8.3"
NAOT_SHA256="7856df15b3608382d65d11754611e0193e1868489b3a9e9535f0bb85b7c61ccf"

c_info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
c_ok()   { printf '\033[1;32m ✓\033[0m %s\n' "$*"; }
c_warn() { printf '\033[1;33m !\033[0m %s\n' "$*"; }

# Cria symlink, fazendo backup se já existir um arquivo real no destino.
link() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    c_ok "já linkado: $dst"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    mv "$dst" "$dst.bak.$(date +%s)"
    c_warn "backup de $dst"
  fi
  ln -s "$src" "$dst"
  c_ok "$dst -> $src"
}

# Responde "y" a todas as perguntas (licenças). O `yes` morre com SIGPIPE
# quando o comando termina, então ignoramos o status dele.
auto_yes() { set +o pipefail; yes | "$@"; local r=$?; set -o pipefail; return $r; }

latest_github_tag() {
  local json; json="$(curl -fsSL "https://api.github.com/repos/$1/releases/latest")"
  grep -m1 '"tag_name"' <<<"$json" | cut -d'"' -f4
}

# ───────────────────────────────────────────── system (sudo)
step_system() {
  c_info "Pacotes do sistema (pede senha do sudo)"
  sudo dnf install -y dnf-plugins-core
  if ! grep -q docker-ce <<<"$(dnf repolist 2>/dev/null)"; then
    sudo dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo
  fi
  sudo dnf install -y \
    docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin \
    gcc kitty zsh nautilus-python unzip curl git gnome-shell-extension-appindicator
  sudo systemctl enable --now docker
  sudo usermod -aG docker "$USER"
  # ícones de bandeja (Docker Desktop, Discord...) no GNOME
  local ext=appindicatorsupport@rgcjonas.gmail.com cur
  cur="$(gsettings get org.gnome.shell enabled-extensions)"
  if ! grep -q "$ext" <<<"$cur"; then
    cur="${cur%]}"; [ "$cur" = "@as [" ] && cur="["
    [ "$cur" = "[" ] && cur="['$ext']" || cur="$cur, '$ext']"
    gsettings set org.gnome.shell enabled-extensions "$cur"
  fi
  c_ok "Docker instalado (saia e entre na sessão para usar sem sudo)"
}

# ───────────────────────────────────────────── tools
step_nvm() {
  c_info "nvm + Node.js LTS"
  if [ ! -s "$HOME/.nvm/nvm.sh" ]; then
    local tag; tag="$(latest_github_tag nvm-sh/nvm)"
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$tag/install.sh" -o "$TMP/nvm.sh"
    PROFILE=/dev/null bash "$TMP/nvm.sh"
  fi
  export NVM_DIR="$HOME/.nvm"; set +u; . "$NVM_DIR/nvm.sh"
  nvm install --lts >/dev/null && nvm alias default 'lts/*' >/dev/null; set -u
  c_ok "node $(node -v)"
}

step_rust() {
  c_info "Rust (rustup)"
  if [ ! -x "$HOME/.cargo/bin/rustup" ]; then
    curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs -o "$TMP/rustup.sh"
    sh "$TMP/rustup.sh" -y --no-modify-path --profile default
  else
    "$HOME/.cargo/bin/rustup" update stable >/dev/null
  fi
  c_ok "$("$HOME/.cargo/bin/rustc" --version)"
}

step_go() {
  c_info "Go"
  local v; v="$(curl -fsSL 'https://go.dev/VERSION?m=text')"; v="${v%%$'\n'*}"
  if [ "$("$HOME/.local/go/bin/go" version 2>/dev/null | awk '{print $3}')" != "$v" ]; then
    curl -fsSL "https://go.dev/dl/$v.linux-amd64.tar.gz" -o "$TMP/go.tgz"
    rm -rf "$HOME/.local/go"; mkdir -p "$HOME/.local"
    tar -C "$HOME/.local" -xzf "$TMP/go.tgz"
  fi
  c_ok "$("$HOME/.local/go/bin/go" version)"
}

step_android() {
  c_info "Android SDK + emulador + AVD"
  export ANDROID_HOME="$HOME/Android/Sdk"
  local clt="$ANDROID_HOME/cmdline-tools/latest/bin"
  if [ ! -x "$clt/sdkmanager" ]; then
    local zip xml
    xml="$(curl -fsSL https://dl.google.com/android/repository/repository2-3.xml)"
    zip="$(grep -oE 'commandlinetools-linux-[0-9]+_latest\.zip' <<<"$xml" | sort -t- -k3 -n | tail -1)"
    curl -fsSL "https://dl.google.com/android/repository/$zip" -o "$TMP/clt.zip"
    mkdir -p "$ANDROID_HOME/cmdline-tools"
    unzip -q "$TMP/clt.zip" -d "$TMP/clt"
    rm -rf "$ANDROID_HOME/cmdline-tools/latest"
    mv "$TMP/clt/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
  fi
  auto_yes "$clt/sdkmanager" --licenses >/dev/null 2>&1 || true
  # atualiza o próprio cmdline-tools (o zip costuma ser antigo)
  auto_yes "$clt/sdkmanager" "cmdline-tools;latest" >/dev/null 2>&1 || true
  if [ -d "$ANDROID_HOME/cmdline-tools/latest-2" ]; then
    rm -rf "$ANDROID_HOME/cmdline-tools/latest"
    mv "$ANDROID_HOME/cmdline-tools/latest-2" "$ANDROID_HOME/cmdline-tools/latest"
  fi
  auto_yes "$clt/sdkmanager" platform-tools emulator "$ANDROID_PLATFORM" "$ANDROID_IMAGE" >/dev/null
  if ! grep -qx "$AVD_NAME" <<<"$("$ANDROID_HOME/emulator/emulator" -list-avds 2>/dev/null)"; then
    echo no | "$clt/avdmanager" create avd -n "$AVD_NAME" -k "$ANDROID_IMAGE" -d "$AVD_DEVICE" >/dev/null
    echo 'hw.keyboard=yes' >> "$HOME/.android/avd/$AVD_NAME.avd/config.ini"
  fi
  c_ok "AVD: $AVD_NAME  (rode: emulator -avd $AVD_NAME)"
  [ -w /dev/kvm ] || c_warn "/dev/kvm sem acesso: o emulador vai ficar lento"
}

step_android_studio() {
  c_info "Android Studio (versão estável mais recente)"
  local dir="$HOME/.local/share/android-studio" json info url sum
  json="$(curl -fsSL https://jb.gg/android-studio-releases-list.json)"
  info="$(python3 -I -c '
import json,sys
for it in json.load(sys.stdin)["content"]["item"]:
    if it.get("channel")=="Release":
        for d in it["download"]:
            if d["link"].endswith("linux.tar.gz"): print(d["link"], d["checksum"], it["build"]); sys.exit()
' <<<"$json")"
  read -r url sum ver <<<"$info"
  if [ -f "$dir/product-info.json" ] && grep -qF "\"$ver\"" "$dir/product-info.json"; then
    c_ok "já instalado ($ver)"
  else
    curl -fL --progress-bar "$url" -o "$TMP/studio.tar.gz"
    echo "$sum  $TMP/studio.tar.gz" | sha256sum -c --quiet -
    rm -rf "$dir"; mkdir -p "$HOME/.local/share"
    tar -xzf "$TMP/studio.tar.gz" -C "$HOME/.local/share"
  fi
  mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
  ln -sf "$dir/bin/studio" "$HOME/.local/bin/studio"
  cat > "$HOME/.local/share/applications/android-studio.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Android Studio
Comment=IDE oficial para desenvolvimento Android
Exec="$dir/bin/studio" %f
Icon=$dir/bin/studio.svg
Categories=Development;IDE;
Terminal=false
StartupWMClass=jetbrains-studio
StartupNotify=true
EOF
  c_ok "Android Studio em $dir (comando: studio)"
}

step_docker_desktop() {
  c_info "Docker Desktop (pede senha do sudo)"
  if rpm -q docker-desktop >/dev/null 2>&1; then c_ok "já instalado"; return; fi
  curl -fL --progress-bar https://desktop.docker.com/linux/main/amd64/docker-desktop-x86_64.rpm -o "$TMP/docker-desktop.rpm"
  rpm -K "$TMP/docker-desktop.rpm" >/dev/null
  sudo dnf install -y "$TMP/docker-desktop.rpm"
  c_ok "Docker Desktop instalado (abra pelo menu; ícone na barra precisa da extensão AppIndicator)"
}

step_tools() { step_nvm; step_rust; step_go; step_android; step_android_studio; }

# ───────────────────────────────────────────── fonts
step_fonts() {
  c_info "JetBrains Mono Nerd Font"
  local dir="$HOME/.local/share/fonts/JetBrainsMonoNerd"
  if ! grep -qi 'JetBrainsMono Nerd Font' <<<"$(fc-list : family)"; then
    local tag; tag="$(latest_github_tag ryanoasis/nerd-fonts)"
    curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/download/$tag/JetBrainsMono.tar.xz" -o "$TMP/jbm.tar.xz"
    mkdir -p "$dir"; tar -xJf "$TMP/jbm.tar.xz" -C "$dir" --wildcards '*.ttf'
    fc-cache -f "$dir" >/dev/null
  fi
  c_ok "fonte instalada"
}

# ───────────────────────────────────────────── kitty
step_kitty() {
  c_info "kitty"
  link "$DOTFILES/kitty/kitty.conf"         "$HOME/.config/kitty/kitty.conf"
  link "$DOTFILES/kitty/current-theme.conf" "$HOME/.config/kitty/current-theme.conf"
  link "$DOTFILES/bin/kitty"                "$HOME/.local/bin/kitty"
}

# ───────────────────────────────────────────── nautilus
step_nautilus() {
  c_info "Nautilus: abrir pastas no kitty"
  link "$DOTFILES/nautilus/scripts/Abrir no Kitty" "$HOME/.local/share/nautilus/scripts/Abrir no Kitty"

  # extensão nautilus-open-any-terminal (versão e hash fixos)
  local whl="$TMP/naot.whl"
  local url
  url="$(curl -fsSL "https://pypi.org/pypi/nautilus-open-any-terminal/$NAOT_VERSION/json" \
        | python3 -I -c 'import json,sys; print([u["url"] for u in json.load(sys.stdin)["urls"] if u["filename"].endswith(".whl")][0])')"
  curl -fsSL "$url" -o "$whl"
  echo "$NAOT_SHA256  $whl" | sha256sum -c --quiet -
  python3 -I -m zipfile -e "$whl" "$TMP/naot"
  local d="$TMP/naot/nautilus_open_any_terminal-$NAOT_VERSION.data/data/share"
  mkdir -p "$HOME/.local/share/nautilus-python/extensions" "$HOME/.local/share/glib-2.0/schemas" \
           "$HOME/.local/share/locale/pt_BR/LC_MESSAGES"
  cp "$d/nautilus-python/extensions/nautilus_open_any_terminal.py" "$HOME/.local/share/nautilus-python/extensions/"
  cp "$d/glib-2.0/schemas/"*.gschema.xml "$HOME/.local/share/glib-2.0/schemas/"
  cp "$d/locale/pt_BR/LC_MESSAGES/nautilus-open-any-terminal.mo" "$HOME/.local/share/locale/pt_BR/LC_MESSAGES/"
  glib-compile-schemas "$HOME/.local/share/glib-2.0/schemas/"
  gsettings set com.github.stunkymonkey.nautilus-open-any-terminal terminal kitty
  rpm -q nautilus-python >/dev/null 2>&1 || c_warn "falta nautilus-python: rode ./install.sh system"
  c_ok "extensão instalada (reinicie o Nautilus: nautilus -q)"
}

# ───────────────────────────────────────────── shell
step_shell() {
  c_info "bash/zsh: carregar shell/env.sh"
  local line="[ -f \"$DOTFILES/shell/env.sh\" ] && . \"$DOTFILES/shell/env.sh\""
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [ -f "$rc" ] || continue
    if grep -qF "shell/env.sh" "$rc"; then c_ok "já configurado: $rc"
    else printf '\n# dotfiles\n%s\n' "$line" >> "$rc"; c_ok "adicionado em $rc"; fi
  done
}

usage() {
  sed -n '2,3p' "$0" | sed 's/^# //'
  echo "Etapas: system (sudo), docker-desktop (sudo), tools, android-studio, fonts, kitty, nautilus, shell, all"
}

[ $# -eq 0 ] && { usage; exit 0; }
for s in "$@"; do
  case "$s" in
    all)      step_system; step_docker_desktop; step_tools; step_fonts; step_kitty; step_nautilus; step_shell ;;
    system|tools|fonts|kitty|nautilus|shell) "step_$s" ;;
    nvm|rust|go|android) "step_$s" ;;
    android-studio) step_android_studio ;;
    docker-desktop) step_docker_desktop ;;
    -h|--help) usage ;;
    *) echo "etapa desconhecida: $s"; usage; exit 1 ;;
  esac
done
c_info "Pronto. Abra um terminal novo."

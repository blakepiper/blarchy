#!/bin/bash
# Seed user defaults and refresh unmodified desktop entry points.

set -euo pipefail

repo=${INSTALL_REPO:-}
if [[ -z $repo || ! -d $repo/config ]]; then
  echo 'Error: INSTALL_REPO must point to the repository checkout.' >&2
  exit 1
fi

seed_file() {
  local source_file="$1"
  local destination="$2"
  local temporary previous="" current="" incoming legacy=""
  local -a options=(-nT)
  local state="${XDG_STATE_HOME:-$HOME/.local/state}/desktop-setup"
  local relative=${source_file#"$repo"/}
  relative=${3:-$relative}
  local baseline="$state/defaults/$relative.sha256"

  # Never replace symlinks or follow a linked directory into another tree.
  local parent=${destination%/*}
  while [[ $parent != "$HOME" && $parent != "/" ]]; do
    [[ ! -L $parent ]] || return 0
    parent=${parent%/*}
  done
  [[ ! -L $destination ]] || return 0
  if [[ -L $source_file ]]; then
    mkdir -p "$(dirname "$destination")"
    cp -anT "$source_file" "$destination"
    return
  fi

  # Migrate checksums from the original flat state directory.
  case "$relative" in
    "config/x-layout/timeline.css")
      legacy="$state/x-timeline.css.sha256"
      previous=7a5833de913fdb85121866c8c689dc99cfe842a687f1107f98a49343526b2728
      ;;
    "config/hypr/hyprland.lua")
      legacy="$state/hyprland.lua.sha256"
      previous=a0f1d09fe183056bc3747db756c5d1299be48146784fbc31d28963bbc4ddda39
      ;;
    "config/hypr/cmatrix/lock.conf")
      legacy="$state/cmatrix-lock.conf.sha256"
      previous=0c87f57ed79f8536755ef381de1408524ecbbf02cd9b27530e3783795e508a90
      ;;
    "config/hypr/hypridle.conf")
      legacy="$state/hypridle.conf.sha256"
      previous=6f229c96411f7306fe3a2a866ef6558a2dfeb5fe20ef7ddd99383f4b8e1fcddf
      ;;
    "config/hypr/hyprlock.conf")
      legacy="$state/hyprlock.conf.sha256"
      previous=4a2296befa4676265890bb35e2f3746c07ebe31d9f9c318fbf4340ba88b1394f
      ;;
    "config/hypr/desktop-settings/background.py")
      legacy="$state/background.py.sha256"
      previous=9292941ad27dfd018e9ae1ac6e9ebe2c423f987492cfbdb0f1383a6845c05c3f
      ;;
    "config/quickshell/shell.qml")
      legacy="$state/shell.qml.sha256"
      previous=3ea07444f8ccce50fd855728351c44d67f397e7561429938ee19f797090b26c1
      ;;
    "config/systemd/user/desktop-session.service")
      previous=f54ecc6ff4bccb289286a1f4e808961109d60c147f3d906789ce0b8c597b8288
      ;;
  esac
  if [[ -f $baseline ]]; then
    previous=$(<"$baseline")
  elif [[ -n $legacy && -f $legacy ]]; then
    previous=$(<"$legacy")
  fi

  incoming=$(sha256sum < "$source_file")
  incoming=${incoming%% *}
  if [[ -e $destination ]]; then
    [[ -f $destination ]] || return 0
    current=$(sha256sum < "$destination")
    current=${current%% *}
    if [[ $current != "$previous" && $current != "$incoming" ]]; then
      printf 'Keeping local changes in %s\n' "$destination"
      return 0
    fi
    options=(-T)
  fi

  if [[ $current != "$incoming" ]]; then
    mkdir -p "$(dirname "$destination")"
    temporary=$(mktemp "$(dirname "$destination")/.seed.XXXXXX")
    if ! cp -a "$source_file" "$temporary" || ! mv "${options[@]}" "$temporary" "$destination"; then
      rm -f -- "$temporary"
      return 1
    fi
    rm -f -- "$temporary"
  fi
  if [[ ! -f $baseline || $previous != "$incoming" ]]; then
    mkdir -p "$(dirname "$baseline")"
    temporary=$(mktemp "$state/.checksum.XXXXXX")
    printf '%s\n' "$incoming" > "$temporary"
    mv -T "$temporary" "$baseline"
  fi
}

seed_tree() {
  local source_dir="$1"
  local destination="$2"
  local source_file relative

  while IFS= read -r -d '' source_file; do
    relative=${source_file#"$source_dir"/}
    seed_file "$source_file" "$destination/$relative"
  done < <(find "$source_dir" \( -type f -o -type l \) -print0)
}

seed_tree "$repo/config" "$HOME/.config"
if [[ -d $repo/themes && ! -L $HOME/.config && ! -L $HOME/.config/desktop-settings ]]; then
  # Compile against the installed compositor headers. An incompatible
  # plugin must not prevent the other desktop themes from installing.
  if [[ -d $repo/themes/windows-7 ]]; then
    bash "$repo/install/aero-bars/build" || echo "Aero title bars could not be built." >&2
  fi
  catalog="$HOME/.local/share/desktop-themes"
  engine="$repo/config/hypr/desktop-settings/themes.py"
  seed_tree "$repo/themes" "$catalog"
  # The checked-in desktop defaults are also the Liquid Glass fallback.
  files=$(python3 -B "$engine" files)
  while IFS= read -r file; do
    seed_file "$repo/config/$file" "$catalog/liquid-glass/config/$file" "themes/liquid-glass/config/$file"
  done <<< "$files"
  XDG_CONFIG_HOME="$HOME/.config" python3 -B "$engine" install
fi
if [[ -d $repo/share ]]; then
  seed_tree "$repo/share" "$HOME/.local/share"
fi
mkdir -p "$HOME/Pictures/Screenshots"

# Interactive Bash: ble.sh, Starship, and local helper commands.
bashrc="$HOME/.bashrc"
touch "$bashrc"
if ! grep -Fq '# >>> desktop setup >>>' "$bashrc"; then
  cat >>"$bashrc" <<'BASHRC'

# >>> desktop setup >>>
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
if [[ $- == *i* && ${TERM-} == "linux" ]]; then
  PS1='[\u@\h \W]\$ '
elif [[ $- == *i* ]]; then
  if [[ -z ${BLE_VERSION-} && -r /usr/share/blesh/ble.sh ]]; then
    source /usr/share/blesh/ble.sh --attach=none
  fi
  if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash --print-full-init)"
  fi
  if [[ -n ${BLE_VERSION-} ]]; then
    # Keep each line clear and redraw in the same Ghostty frame.
    if [[ ${TERM-} == "xterm-ghostty" ]]; then
      bleopt term_synchronized_update_mode=on
    fi
    ble-attach
  fi
fi
# <<< desktop setup <<<
BASHRC
fi

mkdir -p "$HOME/.local/bin"
renderer=$(mktemp "$HOME/.local/bin/.cmatrix-render.XXXXXX")
gcc -O2 "$repo/install/cmatrix-render.c" -lvterm -o "$renderer"
chmod 755 "$renderer"
mv -T "$renderer" "$HOME/.local/bin/cmatrix-render"

# Retire only the original managed picker. Leave clipboard data alone.
picker="$HOME/.local/bin/clipboard-history"
if [[ -f $picker && ! -L $picker ]]; then
  digest=$(sha256sum < "$picker")
  if [[ ${digest%% *} == "a61c6a75d1d929a776b4257c5d4d05726f0c5f69a2c102484a8399a352e0e897" ]]; then
    rm -- "$picker"
  fi
fi

for helper in cmatrix-lock control-menu desktop-session \
  desktop-settings desktop-settings-apply \
  desktop-status displays keep-awake screenshot \
  session-controls settings-menu system-info; do
  cp -a "$repo/bin/$helper" "$HOME/.local/bin/$helper"
done

# Any web shortcut can start the shared Chromium process first.
flags="$HOME/.config/chromium-flags.conf"
if [[ ! -e $flags && ! -L $flags ]]; then
  printf -- '--load-extension=%q\n' "$HOME/.config/x-layout" > "$flags"
fi

python3 "$repo/install/youtube.py"

echo 'User setup complete'

#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

detect_sioyek_dir() {
    case "$(uname -s)" in
        Darwin)
            local app_dir="/Applications/sioyek.app/Contents/MacOS"
            if [ -d "$app_dir" ]; then
                echo "$app_dir"
                return
            fi
            echo "error: sioyek.app not found in /Applications" >&2
            exit 1
            ;;
        Linux)
            local bin
            bin="$(which sioyek 2>/dev/null || true)"
            if [ -z "$bin" ]; then
                echo "error: sioyek not found in PATH" >&2
                exit 1
            fi
            bin="$(readlink -f "$bin")"
            echo "$(dirname "$bin")"
            ;;
        MINGW*|MSYS*|CYGWIN*)
            local bin
            bin="$(which sioyek.exe 2>/dev/null || true)"
            if [ -z "$bin" ]; then
                echo "error: sioyek.exe not found in PATH" >&2
                exit 1
            fi
            echo "$(dirname "$bin")"
            ;;
        *)
            echo "error: unsupported OS" >&2
            exit 1
            ;;
    esac
}

SIOYEK_DIR="$(detect_sioyek_dir)"
echo "sioyek directory: $SIOYEK_DIR"

copy_with_backup() {
    local src="$1" dst="$2"
    if [ -f "$dst" ]; then
        cp "$dst" "${dst}.bak"
        echo "  backed up $(basename "$dst") -> $(basename "$dst").bak"
    fi
    cp "$src" "$dst"
    echo "  installed $(basename "$dst")"
}

echo ""
echo "installing prefs..."
copy_with_backup "$SCRIPT_DIR/prefs.config" "$SIOYEK_DIR/prefs.config"

echo "installing keys (appending to existing)..."
if [ -f "$SIOYEK_DIR/keys.config" ]; then
    cp "$SIOYEK_DIR/keys.config" "$SIOYEK_DIR/keys.config.bak"
    echo "  backed up keys.config -> keys.config.bak"
fi

grep -qF "toggle_custom_color <f8>" "$SIOYEK_DIR/keys.config" 2>/dev/null && KEYS_PATCHED=1 || KEYS_PATCHED=0
if [ "$KEYS_PATCHED" -eq 0 ]; then
    # comment out dark mode f8 binding
    sed -i.sed_bak 's/^toggle_dark_mode <f8>/#toggle_dark_mode <f8>/' "$SIOYEK_DIR/keys.config"
    rm -f "$SIOYEK_DIR/keys.config.sed_bak"
    # append custom bindings
    printf '\n# --- sioyek-config overrides ---\n' >> "$SIOYEK_DIR/keys.config"
    cat "$SCRIPT_DIR/keys.config" >> "$SIOYEK_DIR/keys.config"
    echo "  patched keys.config"
else
    echo "  keys.config already patched, skipping"
fi

echo "installing custom shader..."
mkdir -p "$SIOYEK_DIR/shaders"
copy_with_backup "$SCRIPT_DIR/shaders/custom_colors.fragment" "$SIOYEK_DIR/shaders/custom_colors.fragment"

echo ""
echo "done. restart sioyek to apply changes."

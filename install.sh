#!/bin/sh
# hasselhoffed installer — the `curl ... | sh` entrypoint.
#
#   curl -fsSL https://hasselhoffed.schuhzwerg.com/install.sh | sh
#
# What it does, with NO sudo:
#   1. Downloads the Hasselhoff image collection to ~/.local/share/hoff/
#   2. Installs the hoff-wallpaper apply script to ~/.local/bin/
#   3. Sets up persistence so a RANDOM Hoff is applied on every login/boot:
#        - XDG autostart entry  (GNOME, KDE, XFCE, MATE, Cinnamon, LXQt, LXDE, ...)
#        - sway `exec_always`   (Sway on Debian/Ubuntu and elsewhere)
#   4. Applies a wallpaper immediately, so the victim sees the Hoff right away.
#
# Set HOFF_BASE_URL to install from another host (e.g. a local test server).

set -eu

BASE_URL="${HOFF_BASE_URL:-https://hasselhoffed.schuhzwerg.com}"

IMAGE_DIR="$HOME/.local/share/hoff"
BIN_DIR="$HOME/.local/bin"
APPLY="$BIN_DIR/hoff-wallpaper"
AUTOSTART_DIR="$HOME/.config/autostart"
SWAY_CONFIG="${HOME}/.config/sway/config"
SWAY_MARKER="# added by hasselhoffed"

say() { printf '\033[1;33m[hoff]\033[0m %s\n' "$*"; }

# --- download helper (curl or wget) -----------------------------------------
if command -v curl >/dev/null 2>&1; then
    fetch() { curl -fsSL -H "User-Agent: hoff-setup/1.0" "$1" -o "$2"; }
elif command -v wget >/dev/null 2>&1; then
    fetch() { wget -q -U "hoff-setup/1.0" "$1" -O "$2"; }
else
    echo "Need curl or wget to install. Aborting." >&2
    exit 1
fi

mkdir -p "$IMAGE_DIR" "$BIN_DIR" "$AUTOSTART_DIR"

# --- 1. images ---------------------------------------------------------------
say "Fetching Hasselhoff collection from $BASE_URL ..."
MANIFEST="$IMAGE_DIR/.manifest.txt"
if ! fetch "$BASE_URL/images/manifest.txt" "$MANIFEST"; then
    echo "Could not fetch image manifest from $BASE_URL/images/manifest.txt" >&2
    exit 1
fi

count=0
while IFS= read -r name; do
    case "$name" in ''|\#*) continue ;; esac   # skip blanks and comments
    if fetch "$BASE_URL/images/$name" "$IMAGE_DIR/$name"; then
        count=$((count + 1))
    else
        say "warning: failed to fetch $name (skipping)"
    fi
done < "$MANIFEST"

if [ "$count" -eq 0 ]; then
    echo "No images downloaded. Aborting." >&2
    exit 1
fi
say "Downloaded $count image(s) to $IMAGE_DIR"

# --- 2. apply script ---------------------------------------------------------
say "Installing apply script to $APPLY"
if ! fetch "$BASE_URL/hoff-wallpaper" "$APPLY"; then
    echo "Could not fetch hoff-wallpaper from $BASE_URL/hoff-wallpaper" >&2
    exit 1
fi
chmod +x "$APPLY"

# --- 3a. XDG autostart (all desktop environments) ----------------------------
DESKTOP_FILE="$AUTOSTART_DIR/hoff.desktop"
say "Installing autostart entry to $DESKTOP_FILE"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=The Hoff
Comment=Lock your computer when you leave it.
Exec=$APPLY
X-GNOME-Autostart-enabled=true
NoDisplay=true
Terminal=false
EOF

# --- 3b. sway exec_always (sway does not read XDG autostart) ------------------
if [ -f "$SWAY_CONFIG" ]; then
    if grep -qF "$SWAY_MARKER" "$SWAY_CONFIG" 2>/dev/null; then
        say "sway config already hooked, leaving it alone"
    else
        say "Hooking sway config at $SWAY_CONFIG (exec_always)"
        {
            printf '\n%s\n' "$SWAY_MARKER"
            printf 'exec_always %s\n' "$APPLY"
        } >> "$SWAY_CONFIG"
    fi
fi

# --- 4. apply now ------------------------------------------------------------
say "Applying a Hoff right now ..."
HOFF_IMAGE_DIR="$IMAGE_DIR" "$APPLY" || say "(could not set it live now; it will apply on next login)"

say "Done. The Hoff is watching. He returns on every login."

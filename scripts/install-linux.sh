#!/usr/bin/env bash
#
# Build and install MEEM Marketing as a native Linux app + KDE/KRunner entry.
# The Tauri bundle target is Windows-only (nsis), so this is the Linux path:
# it compiles the release binary, installs it under ~/.local, and writes a
# .desktop file so KRunner / the app menu can find and launch it.
#
# Usage:  ./scripts/install-linux.sh          # build + install
#         ./scripts/install-linux.sh --no-build   # install an already-built binary
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_ID="com.meem.marketing"
BIN_DIR="$HOME/.local/bin"
REAL_BIN="$BIN_DIR/meem-marketing-bin"
WRAPPER="$BIN_DIR/meem-marketing"
ICONS="$HOME/.local/share/icons/hicolor"
APPS="$HOME/.local/share/applications"
DATA="$HOME/.local/share/MEEM Marketing/data"

# Arch ships OpenSSL 4.x as `openssl`, but the locked openssl-sys only accepts
# 1.1/3.x and aborts. Build against the side-by-side `openssl-3` package instead
# (its libssl.so.3 is also what the binary loads at runtime).
OSSL3_PC=/usr/lib/openssl-3/pkgconfig
if [ -d "$OSSL3_PC" ] && [ "$(pkg-config --modversion openssl 2>/dev/null | cut -d. -f1)" != "3" ]; then
  export PKG_CONFIG_PATH="$OSSL3_PC${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
fi

if [ "${1:-}" != "--no-build" ]; then
  # Use `tauri build`, NOT `cargo build`: a plain cargo build produces a binary
  # that loads the frontend from the Vite devUrl (localhost:5174) instead of the
  # embedded assets, so it shows a blank/"connection refused" window. `tauri build`
  # embeds the frontend. --no-bundle skips the Windows-only nsis bundler.
  echo "==> Building production app (tauri build --no-bundle; runs the frontend build too)"
  ( cd "$REPO" && npm run tauri -- build --no-bundle )
fi

SRC_BIN="$REPO/src-tauri/target/release/app"
[ -f "$SRC_BIN" ] || { echo "ERROR: $SRC_BIN not found — build first (drop --no-build)"; exit 1; }

echo "==> Installing binary"
mkdir -p "$BIN_DIR"
install -m755 "$SRC_BIN" "$REAL_BIN"

# Wrapper: WebKitGTK's DMABUF renderer crashes under Wayland (Gdk Error 71) on
# this system, so disable it at launch. Harmless on X11.
cat > "$WRAPPER" <<EOF
#!/usr/bin/env bash
export WEBKIT_DISABLE_DMABUF_RENDERER=1
exec "$REAL_BIN" "\$@"
EOF
chmod 755 "$WRAPPER"

echo "==> Installing icons"
for pair in "32x32:32x32.png" "128x128:128x128.png" "256x256:128x128@2x.png"; do
  size="${pair%%:*}"; file="${pair##*:}"
  mkdir -p "$ICONS/$size/apps"
  install -m644 "$REPO/src-tauri/icons/$file" "$ICONS/$size/apps/$APP_ID.png"
done

echo "==> Ensuring data dir (migrate dev DB if present and target empty)"
mkdir -p "$DATA"
SRC_DB="$REPO/src-tauri/backend/data"
if [ -f "$SRC_DB/meem.db" ] && [ ! -f "$DATA/meem.db" ]; then
  cp -a "$SRC_DB/." "$DATA/"
  echo "    copied dev DB -> $DATA"
fi

echo "==> Writing desktop entry"
mkdir -p "$APPS"
cat > "$APPS/$APP_ID.desktop" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=MEEM Marketing
GenericName=Marketing Dashboard
Comment=MEEM marketing analytics dashboard
Exec=$WRAPPER %u
Icon=$APP_ID
Terminal=false
Categories=Office;X-Marketing;
Keywords=marketing;meem;dashboard;analytics;social;campaign;trikeri;
StartupNotify=true
StartupWMClass=$APP_ID
MimeType=x-scheme-handler/meem;
EOF
chmod 644 "$APPS/$APP_ID.desktop"

echo "==> Refreshing caches"
desktop-file-validate "$APPS/$APP_ID.desktop" || true
update-desktop-database "$APPS" 2>/dev/null || true
gtk-update-icon-cache -f -t "$ICONS" 2>/dev/null || true
kbuildsycoca6 2>/dev/null || kbuildsycoca5 2>/dev/null || true

echo
echo "Installed. Search 'marketing' in KRunner (Alt+Space / Alt+F2)."
echo "  binary : $WRAPPER"
echo "  desktop: $APPS/$APP_ID.desktop"
echo "  data   : $DATA"

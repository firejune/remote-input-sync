#!/bin/bash
set -e

# remote-input-sync installer
# Syncs input source (Korean/English) between local and remote Mac over Screen Sharing
# Usage: curl -fsSL https://raw.githubusercontent.com/firejune/remote-input-sync/main/install.sh | bash

REPO_RAW="https://raw.githubusercontent.com/firejune/remote-input-sync/main"
INSTALL_DIR="$HOME/bin"
ISSW_PATH="$INSTALL_DIR/issw"
TOGGLE_PATH="$INSTALL_DIR/toggle_input_sync.sh"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

info()  { echo -e "${CYAN}▸${NC} $1"; }
ok()    { echo -e "${GREEN}✔${NC} $1"; }
warn()  { echo -e "${YELLOW}⚠${NC} $1"; }
fail()  { echo -e "${RED}✖${NC} $1"; exit 1; }

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║   remote-input-sync installer            ║${NC}"
echo -e "${BOLD}║   Sync input source over Screen Sharing  ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════╝${NC}"
echo ""

# -----------------------------------------------------------
# 1. Prerequisites
# -----------------------------------------------------------
info "Checking prerequisites..."

if [[ "$(uname)" != "Darwin" ]]; then
    fail "This tool only works on macOS."
fi

if ! command -v swiftc &>/dev/null; then
    fail "Swift compiler not found. Install Xcode Command Line Tools:\n  xcode-select --install"
fi

if [[ ! -d "$HOME/.config/karabiner" ]]; then
    warn "Karabiner-Elements not found."
    echo -e "  Install it first: ${CYAN}https://karabiner-elements.pqrs.org${NC}"
    echo -e "  Then re-run this installer."
    exit 1
fi

ok "Prerequisites OK"

# -----------------------------------------------------------
# 2. Remote host
# -----------------------------------------------------------
echo ""
info "Enter the remote Mac hostname (e.g. My-Mac-mini.local):"
read -rp "  Hostname: " REMOTE_HOSTNAME

if [[ -z "$REMOTE_HOSTNAME" ]]; then
    fail "Hostname is required."
fi

info "Enter the SSH username for ${BOLD}${REMOTE_HOSTNAME}${NC} (default: $(whoami)):"
read -rp "  Username [$(whoami)]: " REMOTE_USER
REMOTE_USER="${REMOTE_USER:-$(whoami)}"
REMOTE_HOST="${REMOTE_USER}@${REMOTE_HOSTNAME}"

echo ""
ok "Remote: ${BOLD}${REMOTE_HOST}${NC}"

# -----------------------------------------------------------
# 3. Input toggle key
# -----------------------------------------------------------
echo ""
info "Which key do you use for input source switching?"
echo ""
echo -e "  ${BOLD}1)${NC} ⌘ Cmd + Space  ${YELLOW}(legacy macOS)${NC}"
echo -e "  ${BOLD}2)${NC} ⌃ Ctrl + Space  ${YELLOW}(default macOS)${NC}"
echo -e "  ${BOLD}3)${NC} 🌐 Fn / Globe key"
echo ""
read -rp "  Choose [1/2/3]: " KEY_CHOICE

case "$KEY_CHOICE" in
    1) KEY_DESC="Cmd + Space"
       KARABINER_FROM='{ "key_code": "spacebar", "modifiers": { "mandatory": ["command"], "optional": ["any"] } }' ;;
    2) KEY_DESC="Ctrl + Space"
       KARABINER_FROM='{ "key_code": "spacebar", "modifiers": { "mandatory": ["control"], "optional": ["any"] } }' ;;
    3) KEY_DESC="Fn / Globe"
       KARABINER_FROM='{ "apple_vendor_keyboard_key_code": "function" }' ;;
    *) fail "Invalid choice." ;;
esac

ok "Toggle key: ${BOLD}${KEY_DESC}${NC}"

# -----------------------------------------------------------
# 4. Build issw
# -----------------------------------------------------------
echo ""
info "Building issw..."
mkdir -p "$INSTALL_DIR"

SWIFT_SRC=$(mktemp /tmp/issw_XXXXXX.swift)
curl -fsSL "$REPO_RAW/src/issw.swift" -o "$SWIFT_SRC"
swiftc -O "$SWIFT_SRC" -framework Carbon -o "$ISSW_PATH"
rm -f "$SWIFT_SRC"

chmod +x "$ISSW_PATH"
ok "Installed: ${BOLD}${ISSW_PATH}${NC}"

# -----------------------------------------------------------
# 5. Detect input sources
# -----------------------------------------------------------
info "Detecting input sources..."
CURRENT=$("$ISSW_PATH")
ok "Current input source: ${BOLD}${CURRENT}${NC}"

# -----------------------------------------------------------
# 6. Install toggle script
# -----------------------------------------------------------
info "Installing toggle script..."
TOGGLE_SRC=$(mktemp /tmp/toggle_XXXXXX.sh)
curl -fsSL "$REPO_RAW/toggle_input_sync.sh" -o "$TOGGLE_SRC"
sed "s|__REMOTE_HOST__|${REMOTE_HOST}|g" "$TOGGLE_SRC" > "$TOGGLE_PATH"
rm -f "$TOGGLE_SRC"

chmod +x "$TOGGLE_PATH"
ok "Installed: ${BOLD}${TOGGLE_PATH}${NC}"

# -----------------------------------------------------------
# 7. SSH key setup
# -----------------------------------------------------------
echo ""
info "Checking SSH key authentication..."

if ssh -o ConnectTimeout=3 -o BatchMode=yes "$REMOTE_HOST" 'echo ok' &>/dev/null; then
    ok "SSH key auth already configured"
else
    warn "SSH key auth not set up for ${REMOTE_HOST}"

    if [[ ! -f "$HOME/.ssh/id_ed25519.pub" ]]; then
        info "Generating SSH key..."
        ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519" -N "" -q
    fi

    info "Copying SSH key to ${REMOTE_HOST}..."
    echo -e "  ${YELLOW}You may be prompted for the remote Mac's password.${NC}"
    ssh-copy-id -i "$HOME/.ssh/id_ed25519.pub" "$REMOTE_HOST"

    if ssh -o ConnectTimeout=3 -o BatchMode=yes "$REMOTE_HOST" 'echo ok' &>/dev/null; then
        ok "SSH key auth configured"
    else
        fail "SSH key auth failed. Check your credentials and try again."
    fi
fi

# -----------------------------------------------------------
# 8. Build issw on remote
# -----------------------------------------------------------
echo ""
info "Building issw on remote Mac..."
scp -q "$ISSW_PATH" "${REMOTE_HOST}:/tmp/issw_src.swift" 2>/dev/null || true

# Send the source and build remotely
scp -q "$(dirname "$0" 2>/dev/null || echo /tmp)/issw_XXXXXX.swift" "${REMOTE_HOST}:/tmp/" 2>/dev/null || true
curl -fsSL "$REPO_RAW/src/issw.swift" | ssh "$REMOTE_HOST" 'cat > /tmp/issw_build.swift && mkdir -p ~/bin && swiftc -O /tmp/issw_build.swift -framework Carbon -o ~/bin/issw && rm /tmp/issw_build.swift'

REMOTE_CURRENT=$(ssh "$REMOTE_HOST" '~/bin/issw' 2>/dev/null || echo "unknown")
ok "Remote issw installed (current: ${BOLD}${REMOTE_CURRENT}${NC})"

# -----------------------------------------------------------
# 9. Karabiner configuration
# -----------------------------------------------------------
echo ""
info "Configuring Karabiner-Elements..."

KARABINER_CONFIG="$HOME/.config/karabiner/karabiner.json"
BACKUP="$HOME/.config/karabiner/karabiner.json.backup.$(date +%s)"
cp "$KARABINER_CONFIG" "$BACKUP"
ok "Config backed up: ${BACKUP##*/}"

# Build the new rule JSON
NEW_RULE=$(cat <<EOF
{
    "description": "remote-input-sync: Sync input source with remote Mac (${KEY_DESC})",
    "manipulators": [
        {
            "conditions": [
                {
                    "bundle_identifiers": ["^com\\\\.apple\\\\.ScreenSharing$"],
                    "type": "frontmost_application_if"
                }
            ],
            "from": ${KARABINER_FROM},
            "to": [
                {
                    "shell_command": "${TOGGLE_PATH}"
                }
            ],
            "type": "basic"
        }
    ]
}
EOF
)

# Insert the rule using python3 (available on all modern macOS)
python3 - "$KARABINER_CONFIG" "$NEW_RULE" <<'PYEOF'
import json, sys

config_path = sys.argv[1]
new_rule = json.loads(sys.argv[2])

with open(config_path, 'r') as f:
    config = json.load(f)

rules = config['profiles'][0]['complex_modifications']['rules']

# Remove existing remote-input-sync rules
rules = [r for r in rules if not r.get('description', '').startswith('remote-input-sync:')]
rules.insert(0, new_rule)

config['profiles'][0]['complex_modifications']['rules'] = rules

with open(config_path, 'w') as f:
    json.dump(config, f, indent=4, ensure_ascii=False)

print("Rule injected successfully")
PYEOF

ok "Karabiner rule added"

# -----------------------------------------------------------
# 10. PATH check
# -----------------------------------------------------------
echo ""
if [[ ":$PATH:" != *":$HOME/bin:"* ]]; then
    warn "$HOME/bin is not in your PATH."
    echo -e "  Add this to your shell profile (~/.zshrc):"
    echo -e "  ${CYAN}export PATH=\"\$HOME/bin:\$PATH\"${NC}"
    echo ""
fi

# -----------------------------------------------------------
# Done!
# -----------------------------------------------------------
echo ""
echo -e "${GREEN}${BOLD}✔ Installation complete!${NC}"
echo ""
echo -e "  ${BOLD}How it works:${NC}"
echo -e "  1. Open Screen Sharing and connect to ${BOLD}${REMOTE_HOSTNAME}${NC}"
echo -e "  2. Press ${BOLD}${KEY_DESC}${NC} to toggle input source"
echo -e "  3. Both local and remote will switch in sync"
echo ""
echo -e "  ${BOLD}To uninstall:${NC}"
echo -e "  ${CYAN}rm ~/bin/issw ~/bin/toggle_input_sync.sh${NC}"
echo -e "  Then remove the rule from Karabiner-Elements preferences."
echo ""

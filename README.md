# remote-input-sync

> Sync keyboard input source (Korean/English) between your Mac and a remote Mac over Screen Sharing.

When you control a remote Mac via **Screen Sharing**, pressing the input toggle key (e.g. `Cmd+Space`) only switches the **remote** Mac's input source — your local Mac stays out of sync. This tool fixes that by switching **both** machines simultaneously.

## How it works

```
┌─────────────┐   Karabiner    ┌───────────────────┐   SSH    ┌──────────────┐
│  Local Mac   │──────────────▶│ toggle_input_sync  │────────▶│  Remote Mac  │
│  (keyboard)  │  intercepts   │  switches local    │  async  │  switches    │
│              │  toggle key   │  input source      │         │  input source│
└─────────────┘               └───────────────────┘         └──────────────┘
```

## Quick Install

```bash
curl -fsSL https://raw.githubusercontent.com/firejune/remote-input-sync/main/install.sh | bash
```

The installer will:

1. Build `issw` — a lightweight Swift CLI for switching input sources
2. Ask for your remote Mac's hostname and SSH username
3. Set up SSH key authentication (if needed)
4. Build `issw` on the remote Mac too
5. Install the toggle script with background SSH for minimal delay
6. Add a Karabiner-Elements rule (auto-configured)

## Supported Toggle Keys

| Option | Key Combo | macOS Setting |
|--------|-----------|---------------|
| 1 | `⌘ Cmd + Space` | Legacy |
| 2 | `⌃ Ctrl + Space` | Default |
| 3 | `🌐 Fn / Globe` | Modern keyboards |

You choose during installation.

## Requirements

- **macOS** (both local and remote)
- **[Karabiner-Elements](https://karabiner-elements.pqrs.org)** installed on the local Mac
- **Swift compiler** (`xcode-select --install` if needed)
- **SSH access** to the remote Mac

## Manual Usage

```bash
# Check current input source
~/bin/issw

# Switch to Korean
~/bin/issw com.apple.inputmethod.Korean.2SetKorean

# Switch to English
~/bin/issw com.apple.keylayout.ABC

# List all available input sources
~/bin/issw list
```

## How It Works (Detail)

1. **Karabiner-Elements** intercepts your toggle key *only* when Screen Sharing is in the foreground
2. Instead of the native toggle, it runs `toggle_input_sync.sh`
3. The script switches the **local** input source immediately using `issw`
4. In the background (`&`), it SSHs to the remote Mac and switches there too
5. Result: both machines stay in sync with near-zero perceived delay

## Manual Setup

<details>
<summary>If you prefer to set things up manually (click to expand)</summary>

### 1. Build issw

```bash
curl -fsSL https://raw.githubusercontent.com/firejune/remote-input-sync/main/src/issw.swift -o /tmp/issw.swift
mkdir -p ~/bin
swiftc -O /tmp/issw.swift -framework Carbon -o ~/bin/issw
```

Do the same on the remote Mac via SSH.

### 2. Create toggle script

```bash
cat > ~/bin/toggle_input_sync.sh << 'EOF'
#!/bin/bash
ISSW="$HOME/bin/issw"
REMOTE_HOST="user@remote-mac.local"  # ← change this
ABC="com.apple.keylayout.ABC"
KOREAN="com.apple.inputmethod.Korean.2SetKorean"

current=$("$ISSW")
if [[ "$current" == *"ABC"* ]]; then
    "$ISSW" "$KOREAN" >/dev/null 2>&1
    ssh -o ConnectTimeout=1 -o BatchMode=yes "$REMOTE_HOST" "$ISSW $KOREAN" >/dev/null 2>&1 &
else
    "$ISSW" "$ABC" >/dev/null 2>&1
    ssh -o ConnectTimeout=1 -o BatchMode=yes "$REMOTE_HOST" "$ISSW $ABC" >/dev/null 2>&1 &
fi
EOF
chmod +x ~/bin/toggle_input_sync.sh
```

### 3. Karabiner rule

Add this to `~/.config/karabiner/karabiner.json` inside `profiles[0].complex_modifications.rules`:

```json
{
    "description": "remote-input-sync: Sync input source with remote Mac",
    "manipulators": [
        {
            "conditions": [
                {
                    "bundle_identifiers": ["^com\\.apple\\.ScreenSharing$"],
                    "type": "frontmost_application_if"
                }
            ],
            "from": {
                "key_code": "spacebar",
                "modifiers": { "mandatory": ["command"], "optional": ["any"] }
            },
            "to": [
                { "shell_command": "/Users/you/bin/toggle_input_sync.sh" }
            ],
            "type": "basic"
        }
    ]
}
```

Adjust the `from` field for your toggle key:
- **Ctrl+Space**: `"mandatory": ["control"]`
- **Fn/Globe**: `{ "apple_vendor_keyboard_key_code": "function" }`

</details>

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `swiftc` not found | `xcode-select --install` |
| SSH connection refused | Enable Remote Login: System Settings → General → Sharing |
| Karabiner rule not working | Make sure Karabiner-Elements is running and the rule is enabled |
| Wrong input source ID | Run `~/bin/issw list` to find your input source IDs |

## Uninstall

```bash
rm ~/bin/issw ~/bin/toggle_input_sync.sh
```

Then open **Karabiner-Elements** → Complex Modifications → remove the "remote-input-sync" rule.

## License

MIT

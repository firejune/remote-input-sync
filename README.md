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

## Uninstall

```bash
rm ~/bin/issw ~/bin/toggle_input_sync.sh
```

Then open **Karabiner-Elements** → Complex Modifications → remove the "remote-input-sync" rule.

## License

MIT

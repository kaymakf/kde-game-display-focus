# KDE Game Display Focus
A small KDE Plasma helper script for multi-monitor setups that temporarily switches to a single 'game monitor' while a game is running.

When you launch a game through the script:

- If the game monitor (default: `DP-2`) is connected, disables all other monitors
- Sets the game monitor brightness to 100%
- Remembers the previously enabled monitors, their positions, and brightness
- Restores the original layout when the game exits

## Requirements

- KDE Plasma with `kscreen-doctor`
- `jq`

## Setup
Change the target monitor by editing `GAME_MONITOR` at the top of the script.

Make the script executable:

```bash
chmod +x kde-game-display-focus.sh
```

## Usage

Run your game/command through the script:
```bash
<path-to-script>/kde-game-display-focus.sh <game_command> [args...]
```

Examples (configure a game to run through the script):

**Steam (Launch Options)**  
Set the game’s *Properties → Launch Options* to:
```bash
<path-to-script>/kde-game-display-focus.sh %command%
```

## Notes

- If the configured game monitor is not connected, the script runs the command without changing your layout.
- The script uses `kscreen-doctor -j` to read current output state and applies changes via `kscreen-doctor` output commands.

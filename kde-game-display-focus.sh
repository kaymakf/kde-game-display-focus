#!/bin/bash

# Configuration
GAME_MONITOR="DP-2"
LOG_PREFIX="[KdeGameDisplayFocus]"

# Helper for logging
log() {
    echo "$LOG_PREFIX $1"
}

# Check dependencies
if ! command -v kscreen-doctor &> /dev/null; then
    log "Error: kscreen-doctor not found. Please install plasma-kscreen."
    exit 1
fi

if ! command -v jq &> /dev/null; then
    log "Error: jq not found. Please install jq."
    exit 1
fi

GAME_CMD="$@"

if [ -z "$GAME_CMD" ]; then
    echo "Usage: $0 <game_command> [args...]"
    exit 1
fi

# Get current screen state in JSON format
log "Reading screen configuration..."
CURRENT_STATE=$(kscreen-doctor -j)

# Check if Game Monitor is connected
IS_CONNECTED=$(echo "$CURRENT_STATE" | jq -r --arg monitor "$GAME_MONITOR" '.outputs[] | select(.name == $monitor) | .connected')

if [ "$IS_CONNECTED" != "true" ]; then
    log "$GAME_MONITOR is not connected. Launching game without changing layout."
    exec $GAME_CMD
fi

log "$GAME_MONITOR is connected. Enabling Game Mode."

# 1. Identify currently enabled outputs for restoration
# name, position (x,y), and brightness
ENABLED_CONFIG=$(echo "$CURRENT_STATE" | jq -r '.outputs[] | select(.enabled == true) | "\(.name) \(.pos.x) \(.pos.y) \((.brightness * 100 | round) // "null")"')
ALL_OUTPUTS=$(echo "$CURRENT_STATE" | jq -r '.outputs[].name')

log "Saving current layout (Enabled outputs, positions, & brightness)..."

# 2. Construct Game Mode Command: Enable Game Monitor, Disable others, Set Brightness
CMD_GAME_MODE=""
for out in $ALL_OUTPUTS; do
    if [ "$out" == "$GAME_MONITOR" ]; then
        # Set brightness to 100% for game monitor
        CMD_GAME_MODE="$CMD_GAME_MODE output.$out.enable output.$out.brightness.100"
    else
        CMD_GAME_MODE="$CMD_GAME_MODE output.$out.disable"
    fi
done

# 3. Construct Restore Command: Enable previously enabled outputs at their positions with original brightness
CMD_RESTORE=""
while read -r name x y b; do
    if [ ! -z "$name" ]; then
        CMD_RESTORE="$CMD_RESTORE output.$name.enable output.$name.position.$x,$y"
        if [ "$b" != "null" ]; then
             CMD_RESTORE="$CMD_RESTORE output.$name.brightness.$b"
        fi
    fi
done <<< "$ENABLED_CONFIG"

# Ensure at least one monitor is enabled in restore (fallback)
if [ -z "$CMD_RESTORE" ]; then
    CMD_RESTORE="output.$GAME_MONITOR.enable"
fi


# Apply Game Mode
log "Applying Game Mode layout ($GAME_MONITOR only)..."
kscreen-doctor $CMD_GAME_MODE

# Wait a moment for transitions
sleep 2

# Launch Game
log "Launching game: $GAME_CMD"
$GAME_CMD
EXIT_CODE=$?

# Restore Layout
log "Game exited with code $EXIT_CODE. Restoring original layout..."
kscreen-doctor $CMD_RESTORE

exit $EXIT_CODE


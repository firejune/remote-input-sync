#!/bin/bash
# toggle_input_sync.sh - Sync input source between local and remote Mac
# This script is called by Karabiner-Elements when the input toggle key is pressed
# while Screen Sharing is in the foreground.

ISSW="$HOME/bin/issw"
REMOTE_HOST="__REMOTE_HOST__"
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

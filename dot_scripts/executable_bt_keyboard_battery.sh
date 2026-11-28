#!/bin/bash

DEVICE="/org/freedesktop/UPower/devices/keyboard_dev_D1_00_D1_23_77_19"

INFO=$(upower -i "$DEVICE")

# Check if output is invalid or disconnected
if echo "$INFO" | grep -q "should be ignored"; then
    echo " "
    exit 0
fi

# Extract pure percentage value (e.g. from "percentage: 35%" extract 35)
BATTERY=$(echo "$INFO" | awk -F: '/percentage/ {gsub(/[^0-9]/, "", $2); print $2}')

# Validate that BATTERY is numeric
if [[ "$BATTERY" =~ ^[0-9]+$ ]]; then
    echo " ${BATTERY}%"

    if (( BATTERY < 20 )); then
        LOCKFILE="/tmp/keyboard_battery_low.lock"
        if [[ ! -f "$LOCKFILE" ]]; then
            notify-send -u critical "Keyboard Battery Low" "Battery is at ${BATTERY}%" -i battery-caution
            touch "$LOCKFILE"
        fi
    else
        rm -f /tmp/keyboard_battery_low.lock
    fi
else
    echo " "
fi


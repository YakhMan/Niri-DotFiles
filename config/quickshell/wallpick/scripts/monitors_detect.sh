#!/usr/bin/env bash
if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl monitors -j 2>/dev/null | jq -r '.[].name' && exit 0
fi
if command -v swaymsg >/dev/null 2>&1 && [ -n "${SWAYSOCK:-}" ]; then
    swaymsg -t get_outputs 2>/dev/null | jq -r '.[] | select(.active) | .name' && exit 0
fi
if command -v niri >/dev/null 2>&1 && [ -n "${NIRI_SOCKET:-}" ]; then
    niri msg -j outputs 2>/dev/null | jq -r 'keys[]' && exit 0
fi
if command -v wlr-randr >/dev/null 2>&1; then
    wlr-randr 2>/dev/null | awk '/^[^ ]/ {print $1}' && exit 0
fi
if command -v xrandr >/dev/null 2>&1; then
    xrandr --query 2>/dev/null | awk '/ connected/ {print $1}' && exit 0
fi
exit 1

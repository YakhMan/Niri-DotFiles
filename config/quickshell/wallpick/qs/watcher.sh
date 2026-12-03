#!/bin/bash

CACHE_FILE="/tmp/last_awww_wallpaper"


get_current_wallpaper() {
    awww query | grep -oP '(?<=currently displaying: image: ).*' | head -n1
}


if [ ! -f "$CACHE_FILE" ]; then
    get_current_wallpaper > "$CACHE_FILE"
fi

while true; do 
    CURRENT=$(get_current_wallpaper)
    
    if [ -n "$CURRENT" ] && [ "$CURRENT" != "$(cat $CACHE_FILE 2>/dev/null)" ]; then
        echo "Wallpaper changed to: $CURRENT"
        echo "$CURRENT" > "$CACHE_FILE"
        
        
        matugen image "$CURRENT"  --source-color-index 0
    fi
    
done
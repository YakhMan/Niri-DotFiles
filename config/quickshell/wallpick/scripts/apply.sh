#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
source "$SCRIPT_DIR/env.sh"

STATE_FILE="$WALLPICK_STATE/current.json"
SWWW_TRANSITIONS=" none simple fade left right top bottom wipe wave grow center outer any random "

die() { printf 'wallpick: %s\n' "$*" >&2; exit 1; }

cfg() {
    local v
    v=$(jq -r --arg k "$1" '.[$k] // empty' "$WALLPICK_CONFIG" 2>/dev/null || true)
    printf '%s' "${v:-$2}"
}

running() { pgrep -x "$1" >/dev/null 2>&1; }

detect_backend() {
    if command -v caelestia >/dev/null 2>&1 && pgrep -f '^(qs|quickshell) -c caelestia' >/dev/null 2>&1; then echo caelestia; return; fi
    running hyprpaper && { echo hyprpaper; return; }
    running awww-daemon && { echo awww; return; }
    running swww-daemon && { echo swww; return; }
    running swaybg && { echo swaybg; return; }
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprpaper >/dev/null 2>&1; then echo hyprpaper; return; fi
    local b
    for b in awww swww swaybg hyprpaper; do
        command -v "$b" >/dev/null 2>&1 && { echo "$b"; return; }
    done
    return 1
}

detect_state() {
    local b=$1
    case "$b" in
        caelestia) pgrep -f '^(qs|quickshell) -c caelestia' >/dev/null && echo running || echo available ;;
        hyprpaper|swaybg) running "$b" && echo running || echo available ;;
        awww|swww) running "$b-daemon" && echo running || echo available ;;
        command) echo configured ;;
        *) echo unknown ;;
    esac
}

resolve_backend() {
    local b
    b=$(cfg backend auto)
    if [ "$b" = auto ]; then
        b=$(detect_backend) || die "no wallpaper daemon found (hyprpaper, awww, swww, swaybg or caelestia); set backend to command in $WALLPICK_CONFIG"
    fi
    case "$b" in hyprpaper|awww|swww|swaybg|caelestia|command) ;; *) die "unknown backend '$b'";; esac
    printf '%s' "$b"
}

monitors() {
    bash "$SCRIPT_DIR/monitors_detect.sh" 2>/dev/null | sed '/^$/d' || true
}

wait_for() {
    local i
    for i in $(seq 1 30); do
        "$@" >/dev/null 2>&1 && return 0
        sleep 0.1
    done
    return 1
}

video_frame() {
    local src=$1 frame
    frame="$WALLPICK_CACHE_WALLPAPER/frame_$(printf '%s' "$src" | sha256sum | cut -c1-16).png"
    if [ ! -s "$frame" ]; then
        ffmpeg -y -loglevel error -ss 0.5 -i "$src" -frames:v 1 "$frame" || die "could not extract a frame from $src"
    fi
    printf '%s' "$frame"
}

hyprpaper_set() {
    local img=$1 fit=$2 mon out
    if ! hyprctl hyprpaper listactive >/dev/null 2>&1; then
        setsid hyprpaper >/dev/null 2>&1 &
        wait_for hyprctl hyprpaper listactive || die "hyprpaper did not start"
    fi
    for mon in "${MONS[@]}"; do
        out=$(hyprctl hyprpaper wallpaper "$mon,$img,$fit" 2>&1 || true)
        case "$out" in
            *"not preloaded"*|*"unknown"*|*"invalid"*|*"no such"*)
                hyprctl hyprpaper preload "$img" >/dev/null
                hyprctl hyprpaper wallpaper "$mon,$img" >/dev/null
                hyprctl hyprpaper unload unused >/dev/null 2>&1 || true
                ;;
        esac
    done
}

swww_set() {
    local bin=$1 img=$2 t=$3 mon
    if ! "$bin" query >/dev/null 2>&1; then
        setsid "$bin-daemon" >/dev/null 2>&1 &
        wait_for "$bin" query || die "$bin-daemon did not start"
    fi
    case "$SWWW_TRANSITIONS" in *" $t "*) ;; *) t=fade ;; esac
    if [ "$ALL" = 1 ]; then
        "$bin" img --transition-type "$t" "$img"
    else
        for mon in "${MONS[@]}"; do
            "$bin" img --outputs "$mon" --transition-type "$t" "$img"
        done
    fi
}

swaybg_set() {
    local img=$1 fit=$2 mon pidfile old
    case "$fit" in cover) fit=fill ;; contain) fit=fit ;; fill) fit=stretch ;; esac
    if [ "$ALL" = 1 ]; then
        MONS=("*")
        for pidfile in "$WALLPICK_RUN"/swaybg_*.pid; do
            [ -f "$pidfile" ] && { kill "$(cat "$pidfile")" 2>/dev/null || true; rm -f "$pidfile"; }
        done
    fi
    for mon in "${MONS[@]}"; do
        pidfile="$WALLPICK_RUN/swaybg_${mon//\*/all}.pid"
        old=$(cat "$pidfile" 2>/dev/null || true)
        setsid swaybg -o "$mon" -i "$img" -m "$fit" >/dev/null 2>&1 &
        printf '%s' "$!" > "$pidfile"
        sleep 0.3
        [ -n "$old" ] && kill "$old" 2>/dev/null || true
    done
}

caelestia_set() {
    local img=$1 want="$WALLPICK_RUN/caelestia.want" done="$WALLPICK_RUN/caelestia.done" lock="$WALLPICK_RUN/caelestia.lock"
    if ! qs -c caelestia ipc call wallpaper set "$img" >/dev/null 2>&1; then
        caelestia wallpaper -f "$img"
        return
    fi
    printf '%s' "$img" > "$want"
    setsid bash -c '
        want=$1; done=$2; lock=$3
        exec 9>"$lock"; flock 9
        target=$(cat "$want")
        [ "$target" = "$(cat "$done" 2>/dev/null)" ] && exit 0
        caelestia wallpaper -f "$target" >/dev/null 2>&1 || true
        printf "%s" "$target" > "$done"
        latest=$(cat "$want")
        [ "$latest" = "$target" ] || qs -c caelestia ipc call wallpaper set "$latest" >/dev/null 2>&1 || true
    ' _ "$want" "$done" "$lock" >/dev/null 2>&1 < /dev/null &
}

command_set() {
    local img=$1 t=$2 tpl cmd mon
    tpl=$(cfg command "")
    [ -n "$tpl" ] || die "backend is 'command' but no command is configured in $WALLPICK_CONFIG"
    if [[ "$tpl" == *"{screen}"* ]] && [ "$ALL" != 1 ]; then
        for mon in "${MONS[@]}"; do
            cmd=${tpl//\{path\}/$img}; cmd=${cmd//\{screen\}/$mon}; cmd=${cmd//\{transition\}/$t}
            bash -c "$cmd"
        done
    else
        cmd=${tpl//\{path\}/$img}; cmd=${cmd//\{screen\}/all}; cmd=${cmd//\{transition\}/$t}
        bash -c "$cmd"
    fi
}

persist() {
    local path=$1 backend=$2 name mon hist size
    name=$(basename -- "$path")
    for mon in "${MONS[@]}"; do
        [ -n "$mon" ] && [ "$mon" != "*" ] || continue
        printf '%s' "$path" > "$WALLPICK_CACHE_WALLPAPER/current_$mon"
        printf '%s' "$name" > "$WALLPICK_CACHE_WALLPAPER/current_${mon}_name"
    done
    printf '%s' "$path" > "$WALLPICK_CACHE_WALLPAPER/current_default"
    printf '%s' "$name" > "$WALLPICK_CACHE_WALLPAPER/current_default_name"

    hist="$WALLPICK_CACHE_WALLPAPER/history.txt"
    size=$(cfg historySize 200)
    (
        flock 9
        { printf '%s\n' "$name"; grep -vxF -- "$name" "$hist" 2>/dev/null || true; } | head -n "$size" > "$hist.tmp"
        mv -f "$hist.tmp" "$hist"
    ) 9>"$hist.lock"

    local keys
    keys=$(printf '%s\n' "${MONS[@]}" | sed 's/^\*$//; s/^$/*/' | jq -R . | jq -s .)
    jq -n --arg b "$backend" --arg p "$path" --argjson m "$keys" \
        --slurpfile old <(cat "$STATE_FILE" 2>/dev/null || echo '{}') \
        '($old[0] // {}) | .backend = $b | .screens = ((.screens // {}) + ($m | map({key: ., value: $p}) | from_entries))' \
        > "$STATE_FILE.tmp" && mv -f "$STATE_FILE.tmp" "$STATE_FILE"
}

do_set() {
    local path=$1 screen=${2:-all} transition=${3:-} backend img fit
    [ -f "$path" ] || die "no such file: $path"
    path=$(realpath -- "$path")
    [ -n "$transition" ] || transition=$(cfg transition fade)
    fit=$(cfg fit cover)
    backend=$(resolve_backend)

    ALL=0
    if [ -z "$screen" ] || [ "$screen" = all ]; then
        ALL=1
        mapfile -t MONS < <(monitors)
        [ "${#MONS[@]}" -gt 0 ] || MONS=("")
    else
        MONS=("$screen")
    fi

    img=$path
    if [ "$backend" != command ] && [[ "$(file -b --mime-type -- "$path")" == video/* ]]; then
        img=$(video_frame "$path")
        printf 'wallpick: %s is a video, %s gets a still frame\n' "$(basename -- "$path")" "$backend" >&2
    fi

    case "$backend" in
        hyprpaper) hyprpaper_set "$img" "$fit" ;;
        awww|swww) swww_set "$backend" "$img" "$transition" ;;
        swaybg)    swaybg_set "$img" "$fit" ;;
        caelestia) caelestia_set "$img" ;;
        command)   command_set "$img" "$transition" ;;
    esac

    persist "$path" "$backend"
    printf '%s\n' "$backend"
}

do_restore() {
    [ -f "$STATE_FILE" ] || exit 0
    local backend
    backend=$(resolve_backend)
    [ "$backend" = caelestia ] && exit 0
    jq -r '.screens | to_entries[] | "\(.key)\t\(.value)"' "$STATE_FILE" | while IFS=$'\t' read -r mon path; do
        [ -f "$path" ] || continue
        [ "$mon" = "*" ] && mon=all
        do_set "$path" "$mon" simple >/dev/null
    done
}

do_detect() {
    local b
    if b=$(detect_backend); then
        printf '%s %s\n' "$b" "$(detect_state "$b")"
    else
        printf 'none\n'
        exit 1
    fi
}

do_status() {
    local configured detected
    configured=$(cfg backend auto)
    detected=$(do_detect 2>/dev/null || echo none)
    printf 'backend=%s\ndetected=%s\n' "$configured" "$detected"
    if [ -f "$STATE_FILE" ]; then
        jq -r '.screens | to_entries[] | "current[\(.key)]=\(.value)"' "$STATE_FILE"
    fi
}

case "${1:-}" in
    set)     [ $# -ge 2 ] || die "usage: apply.sh set <path> [screen|all] [transition]"; do_set "$2" "${3:-all}" "${4:-}" ;;
    restore) do_restore ;;
    detect)  do_detect ;;
    status)  do_status ;;
    *) die "usage: apply.sh set <path> [screen|all] [transition] | restore | detect | status" ;;
esac

_wallpick() {
    local cur prev
    cur=${COMP_WORDS[COMP_CWORD]}
    prev=${COMP_WORDS[COMP_CWORD-1]}
    if [ "$COMP_CWORD" -eq 1 ]; then
        COMPREPLY=($(compgen -W "set restore backend dir status help" -- "$cur"))
        return
    fi
    case "${COMP_WORDS[1]}" in
        set)
            if [ "$COMP_CWORD" -eq 2 ]; then COMPREPLY=($(compgen -f -- "$cur")); else COMPREPLY=($(compgen -W "all" -- "$cur")); fi ;;
        backend) COMPREPLY=($(compgen -W "auto hyprpaper awww swww swaybg caelestia command" -- "$cur")) ;;
        dir) COMPREPLY=($(compgen -d -- "$cur")) ;;
    esac
}
complete -o filenames -F _wallpick wallpick

complete -c wallpick -f
complete -c wallpick -n __fish_use_subcommand -a set -d 'apply a wallpaper directly'
complete -c wallpick -n __fish_use_subcommand -a restore -d 're-apply the last wallpaper'
complete -c wallpick -n __fish_use_subcommand -a backend -d 'show or set the wallpaper backend'
complete -c wallpick -n __fish_use_subcommand -a dir -d 'show or set the wallpaper directory'
complete -c wallpick -n __fish_use_subcommand -a status -d 'what is running and configured'
complete -c wallpick -n __fish_use_subcommand -a help -d 'show help'
complete -c wallpick -n '__fish_seen_subcommand_from set; and test (count (commandline -opc)) -eq 2' -F
complete -c wallpick -n '__fish_seen_subcommand_from set; and test (count (commandline -opc)) -eq 3' -a '(bash "$WALLPICK_DIR/scripts/monitors_detect.sh" 2>/dev/null; echo all)'
complete -c wallpick -n '__fish_seen_subcommand_from backend' -a 'auto hyprpaper awww swww swaybg caelestia command'
complete -c wallpick -n '__fish_seen_subcommand_from dir' -a '(__fish_complete_directories)'
complete -c wallpick -s h -l help -d 'show help'
complete -c wallpick -s V -l version -d 'print the version'

# Source handler functions

status is-login; and begin

    # Login shell initialisation
    # Start Hyprland automatically on TTY1
    #if not set -q WAYLAND_DISPLAY; and test "$XDG_VTNR" = 1
    #    exec uwsm start hyprland-uwsm.desktop
    #end

end

status is-interactive; and begin

    # Disable Quickshell reload popup
    set -gx QS_NO_RELOAD_POPUP 1

    # Oh My Posh
    oh-my-posh init fish --config "$HOME/.config/ohmyposh/posh.toml" | source

    # Iris palette sync for Foot
    if string match -q 'foot*' -- "$TERM"; and type -q inotifywait
        set -l iris_dir "$HOME/.cache/iris"
        set -l iris_file "$iris_dir/sequences"

        # Apply the current palette when the shell starts
        if test -f "$iris_file"
            cat "$iris_file" >/dev/tty
        end

        # Watch for palette updates without occupying Fish's input
        bash -c '
            dir="$1"
            file="$dir/sequences"

            inotifywait -m -q -e close_write,moved_to,create \
            --format "%f" "$dir" |
            while IFS= read -r changed; do
                if [ "$changed" = sequences ] && [ -f "$file" ]; then
                    cat "$file" > /dev/tty
                fi
            done
        ' _ "$iris_dir" </dev/null >/dev/null 2>&1 &

        # Restore the palette after programs that alter terminal colors
        function __iris_restore_colors --on-event fish_prompt
            set -l file "$HOME/.cache/iris/sequences"
            if test -f "$file"
                cat "$file" >/dev/tty
            end
        end
    end

end

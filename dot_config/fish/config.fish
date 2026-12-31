set -gx EDITOR nvim
set -gx VISUAL nvim
fish_add_path "$HOME/.local/bin"

set -gx NVM_DIR "$HOME/.nvm"
if test -s "$NVM_DIR/nvm.sh"
    set -l node_path (bash -c 'source "$NVM_DIR/nvm.sh" --no-use && nvm which default')
    if test -x "$node_path"
        set -gx NVM_BIN (path dirname "$node_path")
        fish_add_path --path --move "$NVM_BIN"
    end
end

set -gx PNPM_HOME "$HOME/.local/share/pnpm"
fish_add_path --path --move "$PNPM_HOME/bin"

if status is-interactive
    set -g fish_greeting

    # Refresh generated colors on the next prompt, without restarting the shell.
    function __dotfiles_theme_reload --on-event fish_prompt
        set -l theme "$HOME/.config/fish/conf.d/vague.fish"
        set -l stamp (stat -c %y -- "$theme" 2>/dev/null)
        if test -n "$stamp"; and test "$stamp" != "$__dotfiles_theme_stamp"
            source "$theme"
            set -g __dotfiles_theme_stamp "$stamp"
        end
    end

    alias ll 'ls -l'
    alias edit 'sudo -e'

    zoxide init fish | source
    if test "$TERM" != dumb
        starship init fish | source
    end
end

set -q GHCUP_INSTALL_BASE_PREFIX[1]; or set GHCUP_INSTALL_BASE_PREFIX $HOME ; set -gx PATH $HOME/.cabal/bin /home/braam/.ghcup/bin $PATH # ghcup-env
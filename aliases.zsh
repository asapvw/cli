# =========================================================
# Listing (eza)
# =========================================================

# Better ls
alias ls='eza --icons'

# Detailed listing
alias ll='eza -lh --icons --git'

# Detailed listing including hidden files
alias la='eza -lah --icons --git'

# Tree views
alias tree='eza --tree --icons'
alias lt='eza --tree --icons --level=2'
alias lg='eza -l --icons --git --sort=modified'

# Reuse ls completions for eza (avoids defining a separate completion function)
compdef eza=ls

# Better cat
alias cat='bat --paging=never'
alias catp='bat'  # with paging, for longer files

# =========================================================
# Core utilities
# =========================================================

alias grep='rg --color=auto'
alias diff='diff --color=auto'
alias df='df -h'
alias cl='clear'

# =========================================================
# Navigation
# =========================================================

alias -- -='cd -'  # -- prevents - being parsed as a flag; cd - jumps to previous directory
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

lf() { # zsh follow lf navigation
    tmp=$(mktemp)
    command lf -last-dir-path="$tmp" "$@"
    if [ -f "$tmp" ]; then
        dir=$(cat "$tmp")
        rm -f "$tmp"
        [ -d "$dir" ] && [ "$dir" != "$(pwd)" ] && cd "$dir"
    fi
}

y() { # yazi wrapper: cd to the directory yazi exited in
    local tmp="$(mktemp -t yazi-cwd.XXXXXX)" cwd
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

alias yr='y "$REPOS"'     # browse $REPOS in yazi, cd to where you exit
alias ywr='y "$WINREPOS"' # same for $WINREPOS
alias yz='y "$ZDOTDIR"'     # browse $ZDOTDIR in yazi, cd to where you exit

repo() { # fuzzy-pick a repo under $REPOS and cd into it
  local dir
  dir=$(fd . "$REPOS" --max-depth 1 --type d | fzf --prompt="repo> ")
  [[ -n "$dir" ]] && cd "$dir"
}

# =========================================================
# Editor
# =========================================================

alias v='nvim'
alias vi='nvim'

# =========================================================
# Git
# =========================================================

alias glog='PAGER="less -F -X" git log'                              # -F quit if one screen, -X no clear on exit
alias gadog='PAGER="less -F -X" git log --all --decorate --oneline --graph'
alias dotfiles='git --git-dir=$HOME/.dotfiles --work-tree=$HOME'
alias g='git'
alias gs='git status -sb'
alias gd='git diff'
alias gaa='git add -A'
alias gc='git commit'
alias gp='git push'
alias gl='git log --oneline --graph --decorate -20'
alias lzg='lazygit'

gnb() { # prompt for a branch name, then create it from HEAD and switch to it
    local name
    read -r "name?branch> " || return
    [[ -n "$name" ]] || { print -u2 "gnb: no branch name given"; return 1; }
    git switch -c "$name"
}

# qo-product weekly branches and chunk folders; `qw --help`. Docs: qo-product pm/scripts/qo-week.md
qw() {
    local script=pm/scripts/qo-week.sh main dir
    main=$(git worktree list --porcelain 2>/dev/null | head -1)
    main=${main#worktree }
    [[ -f "$main/$script" ]] || main="$WINREPOS/qo-product"
    if [[ "$1" == go ]]; then
        [[ -n "$2" ]] || { cd "$main"; return }
        dir=$(cd "$main" && bash "$script" path "$2") && cd "$dir"
    elif [[ "$PWD/" == "$main"/* ]]; then
        bash "$main/$script" "$@"
    else
        (cd "$main" && bash "$script" "$@")
    fi
}

# =========================================================
# Package updates
# =========================================================

alias bru='brew update && brew upgrade -y'
alias aptu='sudo apt update && sudo apt upgrade -y'

# =========================================================
# Claude Code
# =========================================================

alias resclaude='claude --resume'
alias cleanpaste='xclip -selection clipboard -o | sed "s/[▏▕│┃]//g" | sed "s/[[:space:]]*$//" | xclip -selection clipboard -i'

# =========================================================
# tmux
# =========================================================

t() { # attach-or-create a tmux session: `t` -> main, `t work` -> work
    tmux new-session -A -s "${1:-main}"
}

# =========================================================
# WSL2
# =========================================================

alias explorer='explorer.exe .'  # opens Windows File Explorer in the current directory
alias clip='clip.exe'            # pipes stdin to the Windows clipboard, e.g. `pwd | clip`
alias op="/mnt/c/Users/BrettVanWagoner/scoop/apps/1password-cli/current/op.exe"    # 1Password CLI runs as the Windows binary with the desktop app's integration switched on

# =========================================================
# QoL 
# =========================================================

als() { # print current aliases, optionally filtered: `als git`
    if (( $# )); then
        alias | sort | grep -i --color=auto -- "$1"
    else
        alias | sort | bat -l zsh --style=plain --paging=never
    fi
}

defs() { # fzf-search aliases & functions defined in this config; Enter prints the live definition
    local -a src=("$ZDOTDIR"/.zshrc "$ZDOTDIR"/{aliases,bindings,fzf,plugins,prompt}.zsh)
    local sel
    # command grep: plain grep is aliased to rg above, and zsh expands aliases
    # inside function bodies at definition time
    sel=$(command grep -nHE '^(alias (-g |-- )?[^= ]+=|(function )?[A-Za-z0-9_.-]+\(\))' $src \
        | sed -E \
            -e 's|^([^:]+):([0-9]+):alias (-g \|-- )?([^=]+)=.*|\4\talias\t\1\t\2|' \
            -e 's|^([^:]+):([0-9]+):(function )?([A-Za-z0-9_.-]+)\(\).*|\4\tfunction\t\1\t\2|' \
        | sort -t$'\t' -k1,1 \
        | fzf --delimiter='\t' --with-nth=1,2 --nth=1 --prompt='defs> ' \
              --preview 'bat --color=always -l zsh --style=numbers --highlight-line {4} {3}' \
              --preview-window 'right:65%:wrap:border-left:+{4}-5') || return
    type -f -- "${sel%%$'\t'*}"
}

pkgsync() { # refresh the package manifests committed in this repo
    # --no-winget: on WSL, dump would otherwise include the Windows winget
    # inventory — that belongs in the dotfiles repo (windows/packages/)
    brew bundle dump --force --no-winget --file="$ZDOTDIR/packages/Brewfile"
    apt-mark showmanual > "$ZDOTDIR/packages/apt-manual.txt"
    print "Updated $ZDOTDIR/packages/ — review with: git -C $ZDOTDIR diff packages"
}

alias home='cd ~'
# alias reload='source $ZDOTDIR/.zshrc'
alias reload='exec zsh'
alias path='echo -e ${PATH//:/\\n}'
alias hist='history'
alias c='clear'
alias reboot='sudo reboot now'

# =========================================================
# Misc
# =========================================================

# Fix CRLF line endings (Windows -> Unix)
fix_crlf() {
  dos2unix "$1" 2>/dev/null || sed -i 's/\r//' "$1"
}

# Video
alias stream='mpv av://v4l2:/dev/video4 --fullscreen --demuxer-lavf-o=input_format=mjpeg,framerate=30 --profile=low-latency --untimed'

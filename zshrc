# Our OS zsh: omerxx-style terminal (minimal Starship prompt, suggestions, modern ls/cat/cd)
[[ -o interactive ]] || return

# history: big, shared between tabs, no duplicates
HISTFILE=~/.zsh_history HISTSIZE=50000 SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks
setopt auto_cd interactive_comments no_beep prompt_subst

export PATH="$HOME/.local/bin:$HOME/bin:$HOME/.npm-global/bin:$PATH"
export EDITOR=${EDITOR:-nano}

# completion: case-insensitive, menu you can arrow through
autoload -Uz compinit && compinit -d ~/.cache/zcompdump
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' menu select
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# emacs keys, plus history search on arrows by what's typed so far
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search; zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search '^[[B' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word '^[[1;5D' backward-word '^[[3~' delete-char

# grey suggestions from history: → or Ctrl+E accepts, Ctrl+W accepts and runs
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
bindkey '^e' autosuggest-accept '^w' autosuggest-execute

# fzf: Ctrl+R history, Ctrl+T files, Alt+C folders
source /usr/share/doc/fzf/examples/key-bindings.zsh 2>/dev/null
export FZF_DEFAULT_OPTS='--height 40% --layout reverse --border rounded --color=bg+:-1,pointer:6,prompt:6,hl:6,hl+:6'

# modern tools
eval "$(zoxide init zsh --cmd cd)"          # cd learns your folders: `cd proj` jumps to ~/…/project
alias l='eza -la --icons --git --group-directories-first'
alias ls='eza --icons --group-directories-first'
alias lt='eza --tree --level=2 --icons --git'
alias cat='batcat --paging=never --style=plain'
alias bat='batcat'
export BAT_THEME=ansi                        # follows the terminal's own (Our OS) colours
cx() { cd "$@" && l; }
fcd() { cd "$(find . -type d -not -path '*/.*' | fzf)" && l; }

# git and navigation shortcuts
alias gst='git status' gc='git commit -m' gca='git commit -a -m' gp='git push origin HEAD'
alias gpu='git pull origin' gco='git checkout' gb='git branch' gdiff='git diff' ga='git add -p'
alias glog="git log --graph --topo-order --pretty='%w(100,0,6)%C(yellow)%h%C(bold)%C(black)%d %C(cyan)%ar %C(green)%an%n%C(bold)%C(white)%s %N' --abbrev-commit"
alias ..='cd ..' ...='cd ../..' ....='cd ../../..'
alias cl='clear'

# atuin takes over Ctrl+R with searchable history; the ↑ arrow keeps the prefix search above
command -v atuin >/dev/null && eval "$(atuin init zsh --disable-up-arrow)"

eval "$(starship init zsh)"

# must be last: colours the command line as you type (red = command not found)
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

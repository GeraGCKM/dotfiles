# --- Entorno ---
typeset -U path                      # sin rutas repetidas en PATH
path=("$HOME/.local/bin" $path)

# Desde SSH: apuntar a la sesión gráfica de niri
if [[ -n $SSH_CONNECTION ]]; then
    export WAYLAND_DISPLAY=wayland-1
    niri_socks=(/run/user/$UID/niri.*.sock(N))
    (( $#niri_socks )) && export NIRI_SOCKET=$niri_socks[1]
    unset niri_socks
fi

# --- Historial ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY          # historial compartido entre terminales
setopt HIST_IGNORE_ALL_DUPS   # sin duplicados
setopt HIST_SAVE_NO_DUPS      # tampoco en el archivo
setopt HIST_IGNORE_SPACE      # comandos que empiezan con espacio no se guardan
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY            # !! se muestra antes de ejecutarse

# --- Comodidad ---
setopt AUTO_CD                # escribir una carpeta = entrar a ella
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT   # cd -<Tab>: carpetas anteriores
setopt INTERACTIVE_COMMENTS
setopt NO_BEEP

# --- Autocompletado (caché en ~/.cache/zsh) ---
zcache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh
[[ -d $zcache ]] || mkdir -p $zcache
autoload -Uz compinit && compinit -d $zcache/zcompdump
zstyle ':completion:*' menu select                    # menú navegable con flechas
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'   # ignora mayúsculas/minúsculas
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path $zcache/completado
unset zcache

# --- Prompt ---
PROMPT='%F{white}%1~ λ%f '

# --- Teclas ---
bindkey -e                              # modo emacs (para practicar vim: bindkey -v)
bindkey '^[[H'    beginning-of-line     # Inicio
bindkey '^[[F'    end-of-line           # Fin
bindkey '^[[3~'   delete-char           # Supr
bindkey '^[[1;5D' backward-word         # Ctrl+izquierda
bindkey '^[[1;5C' forward-word          # Ctrl+derecha

# --- Herramientas ---
(( $+commands[fzf] ))    && source <(fzf --zsh)          # Ctrl+R: historial, Ctrl+T: archivos
(( $+commands[atuin] ))  && eval "$(atuin init zsh --disable-up-arrow)"   # Ctrl+R: atuin (reemplaza a fzf ahí)
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"    # z <carpeta>

# --- ls y cat más legibles (solo al escribirlos a mano, no en scripts) ---
if (( $+commands[eza] )); then
    alias ls='eza --icons=auto --group-directories-first'
    alias ll='eza -l --icons=auto --group-directories-first --git'
    alias la='eza -la --icons=auto --group-directories-first --git'
    alias lt='eza --tree --level=2 --icons=auto'
fi
(( $+commands[bat] )) && alias cat='bat --paging=never --style=plain'

# --- Plugins (este orden importa) ---
for p in zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search; do
    [[ -r /usr/share/zsh/plugins/$p/$p.zsh ]] && source /usr/share/zsh/plugins/$p/$p.zsh
done
unset p
if (( $+widgets[history-substring-search-up] )); then
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
fi

# foot: colores actuales del wallpaper (los escribe ~/.local/bin/foot-colors)
[[ $TERM == foot* && -r ~/.local/state/foot/sequences ]] && command cat ~/.local/state/foot/sequences

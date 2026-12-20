# --- Historial ---
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY          # historial compartido entre terminales
setopt HIST_IGNORE_ALL_DUPS   # sin duplicados
setopt HIST_IGNORE_SPACE      # comandos que empiezan con espacio no se guardan
setopt HIST_REDUCE_BLANKS

# --- Comodidad ---
setopt AUTO_CD                # escribir una carpeta = entrar a ella
setopt INTERACTIVE_COMMENTS

# --- Autocompletado ---
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select                    # menú navegable con flechas
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'   # ignora mayúsculas/minúsculas

# --- Prompt ---
PROMPT='%F{white}%1~ λ%f '

# --- Herramientas ---
source <(fzf --zsh)           # Ctrl+R: buscar en historial, Ctrl+T: buscar archivos
eval "$(zoxide init zsh)"     # z <carpeta>

# --- Plugins (este orden importa) ---
source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

# --- Vim motions (opcional, quita el # cuando quieras practicar) ---
# bindkey -v

# Desde SSH: apuntar a la sesión gráfica de niri
if [[ -n $SSH_CONNECTION ]]; then
    export WAYLAND_DISPLAY=wayland-1
    export NIRI_SOCKET=$(ls /run/user/$(id -u)/niri.*.sock 2>/dev/null | head -n1)
fi
export PATH="$HOME/.local/bin:$PATH"

# foot: colores actuales del wallpaper (los escribe ~/.local/bin/foot-colors)
[[ $TERM == foot* && -r ~/.local/state/foot/sequences ]] && cat ~/.local/state/foot/sequences

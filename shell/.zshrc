# Disable XOFF flow control so C-s reaches tmux (prefix key)
stty -ixon

# Add your own exports, aliases, and functions here.
# Keep this section in sync with .bashrc.
alias vim="nvim"

export UV_HOME="$HOME/.local/bin"
export ZIG_HOME="$HOME/zig"
export ODIN_HOME="$HOME/odin"
export OLS_HOME="$HOME/ols"
[ -d "$ZIG_HOME" ]  && export PATH="$PATH:$ZIG_HOME"
[ -d "$UV_HOME" ]   && export PATH="$PATH:$UV_HOME"
[ -d "$ODIN_HOME" ] && export PATH="$PATH:$ODIN_HOME"
[ -d "$OLS_HOME" ]  && export PATH="$PATH:$OLS_HOME"
[ -f "$UV_HOME/env" ] && . "$UV_HOME/env"

# Load rust
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# Neovim mason-installed LSP servers / tools
[ -d "$HOME/.local/share/nvim/mason/bin" ] && export PATH="$HOME/.local/share/nvim/mason/bin:$PATH"

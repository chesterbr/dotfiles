# shellcheck disable=SC2148 # This will be aliased to .bash_profile, which doesn't need a shebang
# shellcheck disable=SC1091 # Sometimes we won't find (OS/package-specific) files, don't sweat

# Human: This file is ran from ~/.bashrc (because Codespaces), so keep it idempotent!

# If not running interactively, don't do anything
case $- in
*i*) ;;
*) return ;;
esac

prepend_to_path() {
  if [ -d "$1" ] && [[ ":$PATH:" != *":$1:"* ]]; then
    PATH="$1${PATH:+":$PATH"}"
  fi
}

# Codespaces bash prompt theme, modified for my prefs
__bash_prompt() {
  # \[\033[0;30m\] = Black - Regular
  # \[\033[0;31m\] = Red
  # \[\033[0;32m\] = Green
  # \[\033[0;33m\] = Yellow
  # \[\033[0;34m\] = Blue
  # \[\033[0;35m\] = Purple
  # \[\033[0;36m\] = Cyan
  # \[\033[0;37m\] = White
  # \[\033[1;30m\] = Black - Bold
  # \[\033[1;31m\] = Red
  # \[\033[1;32m\] = Green
  # \[\033[1;33m\] = Yellow
  # \[\033[1;34m\] = Blue
  # \[\033[1;35m\] = Purple
  # \[\033[1;36m\] = Cyan
  # \[\033[1;37m\] = White
  # \[\033[4;30m\] = Black - Underline
  # \[\033[4;31m\] = Red
  # \[\033[4;32m\] = Green
  # \[\033[4;33m\] = Yellow
  # \[\033[4;34m\] = Blue
  # \[\033[4;35m\] = Purple
  # \[\033[4;36m\] = Cyan
  # \[\033[4;37m\] = White
  # \[\033[40m\]   = Black - Background
  # \[\033[41m\]   = Red
  # \[\033[42m\]   = Green
  # \[\033[43m\]   = Yellow
  # \[\033[44m\]   = Blue
  # \[\033[45m\]   = Purple
  # \[\033[46m\]   = Cyan
  # \[\033[47m\]   = White
  # \[\033[0m\]    = Text Reset
  local hostname="\[\033[0m\]\h\[\033[0m\]"
  #shellcheck disable=SC2016
  local userpart='`export XIT=$? && [ ! -z "${GITHUB_USER}" ] && echo -n "\[\033[0;37m\]@${GITHUB_USER}" || echo -n "\[\033[0;37m\]\u"`'
  #shellcheck disable=SC2016
  local gitbranch='\[\033[0;36m\](\[\033[1;31m\]$(git symbolic-ref --short HEAD 2>/dev/null)\[\033[0;36m\])'
  local yellow='\[\033[0;33m\]'
  local removecolor='\[\033[0m\]'
  PS1="${hostname}:${yellow}\w ${userpart} ${gitbranch}${removecolor}\$ "
  unset -f __bash_prompt
}
__bash_prompt

if [[ "$(uname -s)" == "Darwin" ]]; then
  ### macOS stuff

  # I don't care about your shell-of-the-week, Apple
  export BASH_SILENCE_DEPRECATION_WARNING=1

  # Homebrew (yes, they change this according to architecture. Why, god, why?)
  if [[ "$(uname -m)" == "arm64" ]]; then
    # For Apple Silicon
    eval "$(/opt/homebrew/bin/brew shellenv)"
  else
    # For Intel
    eval "$(/usr/local/bin/brew shellenv)"
  fi
  # Don't ask for confirmation on brew install/upgrade
  export HOMEBREW_NO_ASK=1
  # shellcheck disable=SC2046
  if [ -f $(brew --prefix)/etc/bash_completion ]; then
    . $(brew --prefix)/etc/bash_completion
  fi

  alias dotfiles="cd ~/.dotfiles; git status"

  # Forcing JDK 21 because of miniTruco, but only if available
  if command -v /usr/libexec/java_home >/dev/null 2>&1; then
    JAVA_21_HOME=$(/usr/libexec/java_home -v 21 2>/dev/null)
    if [ -n "$JAVA_21_HOME" ]; then
      export JAVA_HOME="$JAVA_21_HOME"
    fi
  fi

else
  ### Linux stuff

  if [ -n "$CODESPACES" ]; then
    # Just so I can find this easily
    alias dotfiles="cd /workspaces/.codespaces/.persistedshare/dotfiles; git status"

    if ! shopt -oq posix; then
      if [ -f /usr/share/bash-completion/bash_completion ]; then
        . /usr/share/bash-completion/bash_completion
      elif [ -f /etc/bash_completion ]; then
        . /etc/bash_completion
      fi
    fi

  fi

  # enable color support of ls and also add handy color-related aliases
  if [ -x /usr/bin/dircolors ]; then
    # shellcheck disable=SC2015 # Stock Ubuntu snippet; the fallback-on-failure case is fine here
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
  fi
fi

### OS-neutral stuff

export ANSIBLE_VAULT_PASSWORD_FILE=~/.ansible_vault_pass.txt
export PROMPT_DIRTRIM=2
export COLORTERM=truecolor
# Use VS Code for git/CLI editors; --wait so it blocks until the tab closes and
# exits cleanly (bare `code` leaks terminal mouse codes into TUIs like Claude Code)
export EDITOR="code --wait"
export VISUAL="code --wait"

# 1Password SSH agent: ssh_config's IdentityAgent (set in ~/.ssh/config) only
# covers the `ssh` client itself. Tools that talk to an agent directly - like
# `ssh-keygen -Y sign`, which git uses for commit signing - need SSH_AUTH_SOCK
# exported instead, so set it here too (only if the socket actually exists,
# to stay a no-op on machines without 1Password, e.g. Codespaces).
if [[ "$(uname -s)" == "Darwin" ]]; then
  onepassword_sock="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
else
  onepassword_sock="$HOME/.1password/agent.sock"
fi
if [ -S "$onepassword_sock" ]; then
  export SSH_AUTH_SOCK="$onepassword_sock"
  # A locked 1Password prompts on use, but a stale socket (app not running,
  # or not restarted after an update) just fails, so flag that one up front
  ssh-add -l >/dev/null 2>&1
  if [ $? -eq 2 ]; then
    echo "1Password SSH agent not responding: ssh/git signing won't work until 1Password is running" >&2
  fi
elif [[ "$(uname -s)" == "Darwin" ]]; then
  # No 1Password: ensure ssh key is on the macOS ssh-agent (with passphrase from keychain)
  if ! ssh-add -l 2>/dev/null | grep -q -i "ed25519"; then
    ssh-add --apple-use-keychain ~/.ssh/id_ed25519
  fi
fi
unset onepassword_sock

# ${CURRENT_JOB} stuff
export DISABLE_SPRING=true
export LEFTHOOK_BIN=bin/lefthook

# Machine-local additions (not tracked)
[ -f ~/.bash_profile.local ] && source ~/.bash_profile.local

# General coding stuff
alias m='cd ~/code/chesterbr/minitruco-android'
alias ml='cd ~/code/chesterbr/private-study/python-ml; git status'
# shellcheck disable=SC2142
alias ghclone='__ghclone() { cd ~/code && gh repo clone "$1" "$1" && cd "$1" ; }; __ghclone'
# Updates the main branch (or the current one if you type "gitup this")
# so that your local branch is up to date with the tracked remote, if any
gitup() (
  set -e
  if [ "$1" != "this" ]; then
    git co main
  fi

  branch=$(git rev-parse --abbrev-ref HEAD)
  remote=$(git config branch."$branch".remote 2>/dev/null || echo "origin")
  remote_branch=$(git config branch."$branch".merge 2>/dev/null | sed 's|refs/heads/||')
  echo "== Updating $branch <- $remote/$remote_branch"

  # Cleanup stale remote branches
  git fetch origin --prune
  # Bring current branch up to date
  git pull
  # Delete branches merged to main, except main itself
  git branch --merged main | grep -vE '^\*|main' | xargs -r git branch -d
  # Optimize the repo
  git gc

  if [ -x bin/update ]; then
    bin/update
  else
    echo "bin/update not found; not running it"
  fi

  if [ -f Procfile ] && command -v overmind >/dev/null 2>&1; then
    if overmind status >/dev/null 2>&1; then
      echo "== Overmind is running; restarting its processes"
      overmind restart
    fi
  fi

  echo "== Done"
)

# After Homebrew upgrades node, the corepack yarn shims point at the deleted
# Cellar version, so yarn vanishes and vite_ruby claims vite isn't installed.
# Recreates the shims and restarts vite if overmind is running.
fix_vite() (
  set -e
  shim_dir="$(brew --prefix)/bin"
  rm -f "$shim_dir/yarn" "$shim_dir/yarnpkg"
  corepack enable
  echo "== yarn $(yarn --version)"

  if [ -f Procfile ] && command -v overmind >/dev/null 2>&1; then
    if overmind status >/dev/null 2>&1; then
      echo "== Overmind is running; restarting vite"
      overmind restart vite
    fi
  fi
)

# Starting Claude Code from ~ means answering "no" to the trust prompt (there's
# third-party code under there), so run it from the dotfiles repo instead - that's
# what I'm doing 99% of the time I start it from home. Subshell, so the calling
# shell stays in ~. Claude prints the cwd in its startup banner, so no surprises.
claude() (
  if [ "$PWD" = "$HOME" ] && [ -d ~/code/chesterbr/dotfiles ]; then
    cd ~/code/chesterbr/dotfiles || return 1
    echo "== Started from ~, switching to $PWD"
  fi
  command claude "$@"
)

# Start Claude Code on Fable (org default is Opus) for tasks that need extra thinking
fable() {
  claude --model claude-fable-5 "$@"
}

prepend_to_path ~/bin
prepend_to_path /usr/local/sbin
prepend_to_path ~/.local/bin
prepend_to_path ~/.sync-webdav/bin

eval "$(rbenv init - bash)"

# Shims (vs. the prompt hook in ~/.bashrc) so non-interactive shells spawned from here get
# mise-managed tools too; after rbenv so mise wins where a project pins a version
if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate bash --shims)"
fi

if command -v pyenv >/dev/null 2>&1; then
  export PYENV_ROOT="$HOME/.pyenv"
  export PATH="$PYENV_ROOT/bin:$PATH"
  eval "$(pyenv init -)"
fi

if [ -f "$HOME/.cargo/env" ]; then
  source "$HOME/.cargo/env"
fi

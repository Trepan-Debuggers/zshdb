# !/usr/bin/zsh -f
# Returns 0 if run with a zsh compatible with zshdb
PS4='%(%x:%I): [%?]
'

second_fn() {
  zmodload zsh/parameter
  if ! (( ${+funcfiletrace} )) ; then
    print "Looks like you don't have funcfiletrace."
    print "We need a zsh new enough which has that."
    exit 10
  fi
  fn=$funcfiletrace[-2]
  if [[ $fn != *ok4zshdb.sh:22 ]]; then
    print "Didn't get the answer back from funcfiletrace[1] I was expecting"
    print "Got: $fn"
    exit 15
  fi
}

functrace_no_source() {
  second_fn
}


ensure_is_at_least() {
  local dir file
  for dir in $fpath; do
    file="$dir/is-at-least"
    if [[ -f "$file" && -r "$file" ]]; then
      autoload -Uz is-at-least
      return 0
    fi
  done

  # Search common zsh function directories (including Misc/ and versioned subdirs)
  local -a candidates
  candidates=(
    /usr/share/zsh/"$ZSH_VERSION"/functions/**/is-at-least(N)
    /usr/share/zsh/functions/**/is-at-least(N)
    /usr/local/share/zsh/"$ZSH_VERSION"/functions/**/is-at-least(N)
    /usr/local/share/zsh/functions/**/is-at-least(N)
    /opt/homebrew/share/zsh/functions/**/is-at-least(N)
  )

  if (( ${#candidates} > 0 )); then
    dir=${candidates[1]:h}
    fpath=("$dir" $fpath)
    autoload -Uz is-at-least
    return 0
  fi

  return 1
}


zsh_version_at_least() {
  local ver=${1%%-*}
  local -a cur req
  cur=(${(s:.:)${ZSH_VERSION%%-*}})
  req=(${(s:.:)ver})
  local i max=$(( ${#cur} > ${#req} ? ${#cur} : ${#req} ))
  for (( i = 1; i <= max; i++ )); do
    local c=${cur[i]:-0} r=${req[i]:-0}
    (( c > r )) && return 0
    (( c < r )) && return 1
  done
  return 0
}

zsh_meets_min_version() {
  local req=$1
  if ensure_is_at_least && is-at-least "$req" 2>/dev/null; then
    return 0
  fi
  zsh_version_at_least "$req"
}

if ! zsh_meets_min_version 5.8; then
  print -u2 "zsh needs version 5.8 or greater"
  exit 20
fi
print "$(zsh --version) is recent enough."


functrace_no_source

debug_hook() { . ./ok4zshdb2.sh; }

function get_processor {
    setopt ksharrays
    typeset -a cmd
    cmd=( $(COLUMNS=3000 ps h -o comm -p $$) ) 2>/dev/null
    if (( $? == 0 )); then
        ZSH_PROCESSOR=${cmd[0]}
    else
        # Solaris doesn't have "h" on ps
        cmd=( $(COLUMNS=3000 ps -o args -p $$ | tail -1) ) 2>/dev/null
        ZSH_PROCESSOR=${cmd[0]}
    fi
}

get_processor
$ZSH_PROCESSOR -if ./ok4zshdb3.sh
if (( $? != 1 )) ; then
    print "Your zsh doesn't have the fc -l patches."
fi

. ./trap-bug1.sh && {
  print "Your zsh doesn't handle \$? inside traps properly"
  exit 30
}

# trap-bug1.sh is supposed to exit 0. So if
# you get here, no dice.
print "Internal test error you. You shouldn't be seeing this."
exit 40

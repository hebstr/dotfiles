#!/usr/bin/env bats

SCRIPT="$BATS_TEST_DIRNAME/../../../claude/.claude/hooks/inject-rules.sh"

setup() {
  WORK=$(realpath "$(mktemp -d)")
  STUB_DIR="$WORK/.stubs"
  RULES="$WORK/rules"
  RUNTIME="$WORK/runtime"
  STATE="$WORK/state"
  export WORK STUB_DIR RULES RUNTIME STATE

  mkdir -p "$STUB_DIR" "$RULES" "$RUNTIME" "$STATE"
  for cmd in cat jq awk grep date mkdir wc python3 shfmt; do
    ln -sf "$(command -v "$cmd")" "$STUB_DIR/$cmd"
  done
  for name in pdf docx secrets showboat install chromium agents memory claude-files; do
    printf -- '---\npaths:\n  - "**/*.%s-probe"\n---\n\nBODY-%s\n' "$name" "$name" >"$RULES/$name.md"
  done
}

teardown() {
  rm -rf "$WORK"
}

run_hook() {
  local payload=$1
  # shellcheck disable=SC2016
  run env PATH="$STUB_DIR" HOME="$WORK" CLAUDE_RULES_DIR="$RULES" \
    XDG_RUNTIME_DIR="$RUNTIME" XDG_STATE_HOME="$STATE" \
    /bin/bash -c 'printf "%s" "$1" | /bin/bash "$2"' _ "$payload" "$SCRIPT"
}

read_call() {
  jq -nc --arg t "$1" --arg f "$2" '{session_id: "s1", tool_name: $t, tool_input: {file_path: $f}}'
}

bash_call() {
  jq -nc --arg c "$1" '{session_id: "s1", tool_name: "Bash", tool_input: {command: $c}}'
}

edit_call() {
  jq -nc --arg f "$1" --arg o "$2" --arg n "$3" \
    '{session_id: "s1", tool_name: "Edit", tool_input: {file_path: $f, old_string: $o, new_string: $n}}'
}

write_call() {
  jq -nc --arg f "$1" --arg c "$2" \
    '{session_id: "s1", tool_name: "Write", tool_input: {file_path: $f, content: $c}}'
}

# Writes exactly $2 bytes, so a test states the size the cap compares against.
mk_plan() {
  mkdir -p "$(dirname "$1")"
  head -c "$2" /dev/zero | tr '\0' x >"$1"
}

field() {
  printf '%s' "$output" | jq -r ".hookSpecificOutput.$1 // \"\""
}

@test "stays silent on an unrelated call" {
  run_hook "$(bash_call 'ls -la')"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "denies the first native Read of a PDF and injects pdf.md" {
  run_hook "$(read_call Read "$WORK/a.pdf")"
  [ "$status" -eq 0 ]
  [ "$(field permissionDecision)" = deny ]
  [[ $(field permissionDecisionReason) == *detect-pdf* ]]
  [[ $(field additionalContext) == *BODY-pdf* ]]
}

@test "lets a later native Read of a PDF through once pdf.md is injected" {
  run_hook "$(read_call Read "$WORK/a.pdf")"
  run_hook "$(read_call Read "$WORK/b.PDF")"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "denies the first write to a bats suite and names the skill to load" {
  run_hook "$(read_call Write "$WORK/t.bats")"
  [ "$status" -eq 0 ]
  [ "$(field permissionDecision)" = deny ]
  [[ $(field permissionDecisionReason) == *"Skill tool on bats before"* ]]
  [ "$(field additionalContext)" = "$(field permissionDecisionReason)" ]
}

@test "lets a later write to a bats suite through" {
  run_hook "$(read_call Write "$WORK/t.bats")"
  run_hook "$(read_call Edit "$WORK/other.bats")"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "the bats deny leaves other file types alone" {
  run_hook "$(read_call Write "$WORK/t.sh")"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "injects pdf.md without a decision on a poppler command" {
  run_hook "$(bash_call 'pdftotext -layout report.pdf -')"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-pdf* ]]
  run_hook "$(read_call Read "$WORK/report.pdf")"
  [ -z "$output" ]
}

@test "strips the frontmatter from the injected text" {
  run_hook "$(bash_call 'detect-pdf x.pdf --analyze --json')"
  [[ $(field additionalContext) != *paths:* ]]
  [[ $(field additionalContext) == *'rules/pdf.md, injected by inject-rules.sh'* ]]
}

@test "asks on a Read of a secret file, every time, with secrets.md injected once" {
  run_hook "$(read_call Read "$WORK/project/.env")"
  [ "$(field permissionDecision)" = ask ]
  [[ $(field additionalContext) == *BODY-secrets* ]]
  run_hook "$(read_call Read "$WORK/project/.env")"
  [ "$(field permissionDecision)" = ask ]
  [ -z "$(field additionalContext)" ]
}

@test "asks on a Bash command naming a secret file" {
  run_hook "$(bash_call "sed -E 's/=.*\$/=***/' .env")"
  [ "$(field permissionDecision)" = ask ]
  [[ $(field permissionDecisionReason) == *.env* ]]
}

@test "asks on a secret file named through a glob or a brace expansion" {
  for c in 'cat .env*' 'ls -la .env*' 'cp .env{,.bak}' 'cat *.pem'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [ "$(field permissionDecision)" = ask ] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "asks on a secret file named inside a command or process substitution" {
  # shellcheck disable=SC2016
  for c in 'x=$(cat .env)' 'diff <(sort .env) b' 'cat .env>out'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [ "$(field permissionDecision)" = ask ] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "does not take a bare word or a variable naming a secret for a path" {
  # shellcheck disable=SC2016
  for c in 'echo $OPENROUTER_API_KEY' 'rg -n "secret|apikey" src/' 'git commit -m "fix token refresh"' 'rg max_tokens -n'; do
    run_hook "$(bash_call "$c")"
    [ -z "$output" ] || {
      echo "matched: $c"
      return 1
    }
  done
}

@test "does not take a jq filter for a key file" {
  for c in "jq -r '.[] | select(.key == 1)' f.json" "jq '.[].key' f.json" "jq '.[0].key' f.json"; do
    run_hook "$(bash_call "$c")"
    [ -z "$output" ] || {
      echo "matched: $c"
      return 1
    }
  done
  run_hook "$(bash_call 'openssl x509 -in server.pem -noout')"
  [ "$(field permissionDecision)" = ask ]
}

@test "still asks on a path-like or existing word naming a secret" {
  mkdir -p "$WORK/project"
  : >"$WORK/project/secrets"
  for c in 'cd proj && cat my-secret.yml' 'cat conf/password' 'cat secrets'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(jq -nc --arg d "$WORK/project" --arg c "$c" '{session_id: "s1", cwd: $d, tool_name: "Bash", tool_input: {command: $c}}')"
    [ "$(field permissionDecision)" = ask ] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "matches each secret pattern" {
  for p in .env.local .envrc .secrets .pgpass .netrc credentials.toml server.pem tls.key cert.pfx id_rsa.pub id_ed25519 conf/my-secret.yml db_password.txt api_key.json gh-token.txt; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(read_call Read "$WORK/$p")"
    [ "$(field permissionDecision)" = ask ] || {
      echo "not matched: $p"
      return 1
    }
  done
}

@test "leaves template variants, source files named token and the rules themselves alone" {
  for p in .env.example config.template creds.sample src/tokenizer.py notes/token.md; do
    run_hook "$(read_call Read "$WORK/$p")"
    [ -z "$output" ] || {
      echo "matched: $p"
      return 1
    }
  done
  run_hook "$(read_call Read "$RULES/secrets.md")"
  [ -z "$output" ]
  run_hook "$(bash_call 'rg -n patterns claude/.claude/rules/secrets.md ~/.claude/rules/secrets.md')"
  [ -z "$output" ]
}

@test "denies a memory write through the link and names the resolved file" {
  for t in Write Edit MultiEdit; do
    run_hook "$(read_call "$t" "$WORK/.claude/memory/feedback_x.md")"
    [ "$(field permissionDecision)" = deny ] || {
      echo "not denied: $t"
      return 1
    }
    [[ $(field permissionDecisionReason) == *"write $WORK/dotfiles/claude/.claude/memory/feedback_x.md instead"* ]]
  done
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(read_call Edit "$WORK/.claude/memory/MEMORY.md")"
  [[ $(field permissionDecisionReason) == *"$WORK/dotfiles/claude/.claude/memory/MEMORY.md"* ]]
  [[ $(field additionalContext) == *BODY-memory* ]]
}

@test "lets a Read through the memory link pass without a decision" {
  run_hook "$(read_call Read "$WORK/.claude/memory/MEMORY.md")"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "injects memory.md without a decision on a write to the canonical store" {
  run_hook "$(read_call Edit "$WORK/dotfiles/claude/.claude/memory/MEMORY.md")"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-memory* ]]
}

@test "denies a new memory file once the index is over the line ceiling" {
  STORE="$WORK/dotfiles/claude/.claude/memory"
  mkdir -p "$STORE"
  seq 171 | sed 's/^/- f/;s/$/.md: x/' >"$STORE/MEMORY.md"
  run_hook "$(read_call Write "$STORE/feedback_new.md")"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field permissionDecisionReason) == *"at 171 lines, over the 170-line ceiling"* ]]
  [[ $(field permissionDecisionReason) == *"admission test"* ]]
  [[ $(field permissionDecisionReason) != *"New memory file"* ]]
  [[ $(field additionalContext) == *BODY-memory* ]]
}

@test "leaves the prune path open over the ceiling, and asks without denying at it" {
  STORE="$WORK/dotfiles/claude/.claude/memory"
  mkdir -p "$STORE"
  seq 171 | sed 's/^/- f/;s/$/.md: x/' >"$STORE/MEMORY.md"
  printf 'body\n' >"$STORE/feedback_old.md"
  for p in MEMORY.md feedback_old.md; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(read_call Edit "$STORE/$p")"
    [ -z "$(field permissionDecision)" ] && [[ $(field additionalContext) == *BODY-memory* ]] || {
      echo "denied or silent: $p"
      return 1
    }
  done
  seq 170 | sed 's/^/- f/;s/$/.md: x/' >"$STORE/MEMORY.md"
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(read_call Write "$STORE/feedback_new.md")"
  [ "$(field permissionDecision)" = ask ]
  [[ $(field additionalContext) == *BODY-memory* ]]
}

@test "asks on every Write creating a memory file, and nowhere else in the store" {
  STORE="$WORK/dotfiles/claude/.claude/memory"
  mkdir -p "$STORE"
  printf -- '- f.md: x\n' >"$STORE/MEMORY.md"
  printf 'body\n' >"$STORE/feedback_old.md"
  for i in 1 2; do
    run_hook "$(read_call Write "$STORE/feedback_new.md")"
    [ "$(field permissionDecision)" = ask ] || {
      echo "not asked on creation $i"
      return 1
    }
    [[ $(field permissionDecisionReason) == *"admission test of $RULES/memory.md"* ]]
    [[ $(field permissionDecisionReason) == *"What consumes this note"* ]]
  done
  for shape in "Write $STORE/feedback_old.md" "Write $STORE/MEMORY.md" "Edit $STORE/feedback_old.md" "Edit $STORE/MEMORY.md" "Edit $STORE/feedback_missing.md"; do
    read -r t p <<<"$shape"
    run_hook "$(read_call "$t" "$p")"
    [ -z "$(field permissionDecision)" ] || {
      echo "decided on: $shape"
      return 1
    }
  done
}

@test "denies a write that grows an over-cap plan file, at both path shapes" {
  for p in project/.claude/PLAN.md project/PLAN.md project/.agents/plan/PLAN.md; do
    mk_plan "$WORK/$p" 20001
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(edit_call "$WORK/$p" x xx)"
    [ "$(field permissionDecision)" = deny ] || {
      echo "not denied: $p"
      return 1
    }
    [[ $(field permissionDecisionReason) == *"at 20001 bytes, over the 20000-byte ceiling"* ]] || {
      echo "reason misses the sizes: $(field permissionDecisionReason)"
      return 1
    }
    [[ $(field permissionDecisionReason) == *"current intent"* ]]
  done
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(write_call "$WORK/project/PLAN.md" "$(head -c 20002 /dev/zero | tr '\0' x)")"
  [ "$(field permissionDecision)" = deny ]
}

@test "lets a write that shrinks an over-cap plan file through" {
  mk_plan "$WORK/project/.claude/PLAN.md" 20001
  run_hook "$(edit_call "$WORK/project/.claude/PLAN.md" xx x)"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-claude-files* ]]
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(write_call "$WORK/project/.claude/PLAN.md" short)"
  [ -z "$(field permissionDecision)" ]
}

@test "lets a growing write to a plan under the cap through" {
  mk_plan "$WORK/project/.claude/PLAN.md" 19999
  run_hook "$(edit_call "$WORK/project/.claude/PLAN.md" x xx)"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-claude-files* ]]
}

@test "fails open on an over-cap plan when python3 is absent" {
  mk_plan "$WORK/project/.claude/PLAN.md" 20001
  rm -f "$STUB_DIR/python3"
  run_hook "$(edit_call "$WORK/project/.claude/PLAN.md" x xx)"
  [ "$status" -eq 0 ]
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-claude-files* ]]
}

@test "leaves a PLAN-<TOPIC>.md untouched over the cap" {
  mk_plan "$WORK/dotfiles/.agents/plan/PLAN-SESSION-DISCIPLINE.md" 20001
  run_hook "$(edit_call "$WORK/dotfiles/.agents/plan/PLAN-SESSION-DISCIPLINE.md" x xx)"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-claude-files* ]]
}

@test "injects claude-files.md on a write to a file meant for Claude" {
  for p in project/.claude/PLAN.md project/.claude/notes/DESIGN-X.md project/CLAUDE.md opencode/AGENTS.md dotfiles/_meta/notes/some-reco.md \
    project/.agents/plan/PLAN.md project/.agents/design/DESIGN-X.md project/.agents/handoff/HANDOFF.md project/.agents/reco/RECO-X.md; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(read_call Edit "$WORK/$p")"
    [[ $(field additionalContext) == *BODY-claude-files* ]] || {
      echo "missed: $p"
      return 1
    }
  done
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(read_call Edit "$WORK/project/README.md")"
  [ -z "$output" ]
}

@test "leaves a .agents path outside the four note folders without claude-files.md" {
  for p in home/.agents/skills/some-skill/README.md project/.agents/notes.md; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(read_call Edit "$WORK/$p")"
    [[ $(field additionalContext) != *BODY-claude-files* ]] || {
      echo "injected on: $p"
      return 1
    }
  done
}

@test "injects memory.md and claude-files.md together on a memory write" {
  run_hook "$(read_call Write "$WORK/dotfiles/claude/.claude/memory/feedback_x.md")"
  [[ $(field additionalContext) == *BODY-memory*BODY-claude-files* ]]
}

@test "injects agents.md on the first Agent call only" {
  run_hook "$(jq -nc '{session_id: "s1", tool_name: "Agent", tool_input: {prompt: "x"}}')"
  [[ $(field additionalContext) == *BODY-agents* ]]
  run_hook "$(jq -nc '{session_id: "s1", tool_name: "Agent", tool_input: {prompt: "y"}}')"
  [ -z "$output" ]
}

@test "refuses the first install command with install.md injected, for each trigger" {
  # shellcheck disable=SC2016,SC2088
  for c in 'sudo apt install jq' 'sudo -A apt-get install -y jq' "sudo -A bash -c 'apt-get update'" \
    'uv tool install ruff' 'uv tool upgrade --all' 'uv python install 3.14' 'uv python upgrade' \
    'pip install x' 'pip3 install x' 'uv pip install x' 'cargo install x' 'npm install -g x' 'npm i --global x' \
    'snap install x' 'sudo snap refresh' 'cd ~/dotfiles && stow -n claude' 'ln -s a b' 'ln -f -s a b' \
    'ln -sfn a b' 'ln --symbolic a b' 'claude plugin install foo' 'systemctl --user restart x' 'sys-update cargo' \
    'for t in a b; do uv tool install "$t"; done' 'if true; then sys-update; fi' 'if false; then :; else stow x; fi' \
    'GGSQL_SKIP_GENERATE=1 cargo install x' 'DEBIAN_FRONTEND=noninteractive apt-get install -y jq' \
    'A="b c" stow x' 'bin-update/.local/bin/sys-update cargo' '~/.local/bin/sys-update' $'uv tool \\\n  install x' \
    $'echo a\\\\\nstow x' 'env stow x' 'echo `stow x`' 'T=$(mktemp -d) stow x' 'PATH="$HOME/bin":$PATH stow x' \
    'timeout 5 stow x' '"$HOME/.local/bin/sys-update"' 'nohup sys-update' 'env FOO=bar stow x' 'env -i FOO=1 ln -s a b' \
    'exec stow x' 'nice stow x' 'stdbuf -oL stow x' '/usr/bin/bash -c "stow x"'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field permissionDecision) == deny && $(field additionalContext) == *BODY-install* && $(field additionalContext) != *BODY-showboat* ]] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "lets the retry through once install.md is delivered" {
  run_hook "$(bash_call 'stow claude')"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field permissionDecisionReason) == *rules/install.md*retry* ]]
  run_hook "$(bash_call 'stow claude')"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "refuses again while another block takes the room of install.md" {
  awk 'BEGIN { for (i = 0; i < 9400; i++) printf "x"; print "" }' >"$RULES/pdf.md"
  run_hook "$(bash_call 'sudo apt install ./report.pdf')"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field additionalContext) == *"read $RULES/install.md before acting on this call"* ]]
  run_hook "$(bash_call 'sudo apt install ./report.pdf')"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field additionalContext) == *BODY-install* ]]
  run_hook "$(bash_call 'sudo apt install ./report.pdf')"
  [ -z "$output" ]
}

@test "does not refuse an install command when install.md does not exist" {
  rm "$RULES/install.md"
  run_hook "$(bash_call 'stow claude')"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "leaves commands that only look like an install alone" {
  # shellcheck disable=SC2016
  for c in 'ln a b' 'cargo build' 'npm install' 'uv sync' 'sudo -A ufw status' 'echo cargo install' 'command -v stow' \
    'shellcheck bin-update/.local/bin/sys-update' 'x=$(dirname stow)' 'x="$(ls stow)"' 'for f in stow; do cat "$f"; done' \
    'command -v showboat' 'showboat-x --help' 'apt' 'systemctl'; do
    run_hook "$(bash_call "$c")"
    [ -z "$output" ] || {
      echo "matched: $c"
      return 1
    }
  done
}

@test "delivers the real install.md whole and under the cap" {
  cp "$BATS_TEST_DIRNAME/../../../claude/.claude/rules/install.md" "$RULES/install.md"
  run_hook "$(bash_call 'stow claude')"
  context=$(field additionalContext)
  last=$(awk 'NF {line = $0} END {print line}' "$RULES/install.md")
  [[ $context == *"$last"* ]]
  [[ $context != *'not injected'* ]]
  ((${#context} <= 9500))
}

@test "injects showboat.md alone and without a decision on a showboat command" {
  run_hook "$(bash_call 'showboat init notes.md Setup')"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-showboat* ]]
  [[ $(field additionalContext) != *BODY-install* ]]
}

@test "reads the code of a showboat exec as a command" {
  # shellcheck disable=SC2016
  for c in 'showboat exec n.md bash "uv tool install x"' "showboat exec n.md sh 'stow claude'" \
    'showboat --workdir /tmp exec n.md bash "sudo -A apt-get update"' 'cd x && showboat exec "$f" bash "ln -s a b"' \
    'showboat exec n.md bash "GGSQL_SKIP_GENERATE=1 cargo install x"'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field permissionDecision) == deny && $(field additionalContext) == *BODY-install* ]] || {
      echo "missed: $c"
      return 1
    }
  done
  run_hook "$(bash_call 'showboat exec n.md bash "sudo-askpass"')"
  [[ $(field permissionDecisionReason) == *'sudo -A -v'* ]]
}

@test "takes a trigger word closed by a quote or a shell operator" {
  # shellcheck disable=SC2016
  for c in 'showboat exec n.md bash "sys-update"' "showboat exec n.md bash 'stow'" "sudo -A bash -c 'sys-update'" \
    'x=$(sys-update)' 'sys-update; echo done' 'sys-update&& echo done' 'sys-update|tail' 'sys-update>log'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field permissionDecision) == deny && $(field additionalContext) == *BODY-install* ]] || {
      echo "missed: $c"
      return 1
    }
  done
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(bash_call 'showboat; ls')"
  [[ $(field additionalContext) == *BODY-showboat* ]]
}

@test "does not take a showboat note naming an install for one" {
  run_hook "$(bash_call 'showboat note n.md "stow the package, then uv tool install x"')"
  [ -z "$(field permissionDecision)" ]
  [[ $(field additionalContext) == *BODY-showboat* ]]
}

@test "denies a direct run of sudo-askpass, every time" {
  # shellcheck disable=SC2016,SC2088
  for c in 'sudo-askpass' '~/.local/bin/sudo-askpass' '"$HOME/.local/bin/sudo-askpass"' \
    'bash bin-system/.local/bin/sudo-askpass' '"$SUDO_ASKPASS"' '${SUDO_ASKPASS} prompt' 'x=$(sudo-askpass)' \
    'timeout 5 sudo-askpass' 'true && sudo-askpass>out' 'DISPLAY=:0 sudo-askpass' 'DISPLAY=:0 "$SUDO_ASKPASS" test' \
    'bash -x bin-system/.local/bin/sudo-askpass' 'sh -x ~/.local/bin/sudo-askpass test' 'bash -c "sudo-askpass"' \
    'if sudo-askpass; then echo ok; fi' 'for i in 1; do sudo-askpass; done' '{ sudo-askpass; }' \
    'time sudo-askpass' '! sudo-askpass' 'bash --posix sudo-askpass' '/bin/bash $SUDO_ASKPASS' 'env sudo-askpass' \
    'env X=1 sudo-askpass'; do
    for attempt in 1 2; do
      run_hook "$(bash_call "$c")"
      [[ $(field permissionDecision) == deny && $(field permissionDecisionReason) == *'sudo -A -v'* ]] || {
        echo "not denied on attempt $attempt: $c"
        return 1
      }
    done
  done
}

@test "leaves reading, linting and testing sudo-askpass alone" {
  # shellcheck disable=SC2016
  for c in 'sudo -A -v' 'cat bin-system/.local/bin/sudo-askpass' 'shellcheck bin-system/.local/bin/sudo-askpass' \
    'bats _meta/tests/sudo-askpass.bats' 'echo "$SUDO_ASKPASS"' 'command -v sudo-askpass' \
    'SUDO_ASKPASS=/x sudo -A -v' '[ -x "$SUDO_ASKPASS" ]' 'SUDO_ASKPASS=~/.local/bin/sudo-askpass sudo -A -v' \
    'SUDO_ASKPASS="$HOME/.local/bin/sudo-askpass" sudo -A -v' 'bash -n bin-system/.local/bin/sudo-askpass' \
    $'git add a \\\n  bin-system/.local/bin/sudo-askpass' $'shellcheck a \\\n  bin-update/.local/bin/sys-update'; do
    run_hook "$(bash_call "$c")"
    [ -z "$output" ] || {
      echo "matched: $c"
      return 1
    }
  done
}

@test "does not take a quoted pattern or a text argument naming a trigger for the command" {
  # shellcheck disable=SC2016
  for c in "rg -n 'a|sudo-askpass|b' f" "rg 'x|stow' f" 'echo "sudo-askpass"' 'showboat note d.md "sudo -A apt install x"' \
    'for t in stow apt; do echo "$t"; done' 'cargo install-update -l' 'command -v stow' 'cat sudo-askpass' \
    'showboat exec n.md bash "echo stow"' 'ls "$SUDO_ASKPASS"'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field permissionDecision) != deny && $(field additionalContext) != *BODY-install* ]] || {
      echo "matched: $c"
      return 1
    }
  done
}

@test "reads a double-quoted showboat exec code holding an expansion" {
  # shellcheck disable=SC2016
  for c in 'showboat exec n.md bash "sudo -A apt install -y $S/x"' 'showboat exec n.md bash "stow $PKG"' \
    'showboat exec n.md bash "cd $(pwd) && stow x"' 'bash -c "sudo -A bash -c \"apt-get update\""'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field permissionDecision) == deny && $(field additionalContext) == *BODY-install* ]] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "re-reads a shell string to a depth of three and no further" {
  run_hook "$(bash_call "bash -c 'bash -c \"bash -c \\\"stow x\\\"\"'")"
  [[ $(field additionalContext) == *BODY-install* ]]
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(bash_call "bash -c 'bash -c \"bash -c \\\"bash -c \\\\\\\"stow x\\\\\\\"\\\"\"'")"
  [ -z "$output" ]
}

@test "decides nothing on the shfmt divergences, where bash would run the command" {
  # shellcheck disable=SC2016
  for c in 'echo $(true)#; stow x' $'# note \\\nstow x' $'ls # note \\\nstow x' $'# note \\\nsudo-askpass' \
    'echo $(true)#; sudo-askpass' $'sys-update\n# note \\\nstow x' 'stow x; echo $(true)#'; do
    run_hook "$(bash_call "$c")"
    [ -z "$output" ] || {
      echo "matched: $c"
      return 1
    }
  done
}

@test "reads a command followed by an empty comment" {
  for c in $'stow x \x23' $'\x23\nstow x'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field permissionDecision) == deny && $(field additionalContext) == *BODY-install* ]] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "decides nothing on a command shfmt cannot parse, or when shfmt is absent" {
  run_hook "$(bash_call 'stow "x')"
  [ -z "$output" ]
  rm "$STUB_DIR/shfmt"
  run_hook "$(bash_call 'stow x')"
  [ -z "$output" ]
  run_hook "$(bash_call 'sudo-askpass')"
  [ -z "$output" ]
}

@test "takes a command on a later line of a multi-line command" {
  run_hook "$(bash_call $'cd ~/dotfiles\nstow claude')"
  [[ $(field additionalContext) == *BODY-install* ]]
  run_hook "$(bash_call $'P=$(mktemp -d)\nchromium --headless=new --screenshot a.html')"
  [[ $(field additionalContext) == *BODY-chromium* ]]
}

@test "does not take a word containing stow or apt for the command" {
  run_hook "$(bash_call 'stow-rprofile && echo apt')"
  [ -z "$output" ]
}

@test "injects docx.md on libreoffice and on a .docx read" {
  run_hook "$(bash_call 'libreoffice --headless --convert-to pdf a.odt')"
  [[ $(field additionalContext) == *BODY-docx* ]]
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(bash_call 'soffice --headless --convert-to pdf a.odt')"
  [[ $(field additionalContext) == *BODY-docx* ]]
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(read_call Read "$WORK/r.docx")"
  [[ $(field additionalContext) == *BODY-docx* ]]
}

@test "injects chromium.md on a chromium command" {
  # shellcheck disable=SC2016
  run_hook "$(bash_call 'P=$(mktemp -d); timeout 60 chromium --headless=new --screenshot a.html')"
  [[ $(field additionalContext) == *BODY-chromium* ]]
  for c in '/snap/bin/chromium --headless=new a.html' 'chromium-browser --headless=new a.html' 'firefox --screenshot a.png a.html'; do
    rm -f "$RUNTIME"/claude-code-rules-*
    run_hook "$(bash_call "$c")"
    [[ $(field additionalContext) == *BODY-chromium* ]] || {
      echo "missed: $c"
      return 1
    }
  done
}

@test "does not take a file or a search pattern naming a tool for the command" {
  run_hook "$(bash_call 'wc -m chromium.md && rg -n "libreoffice|firefox" notes.txt')"
  [ -z "$output" ]
}

@test "resolves a bare file name against the cwd before exempting the rules" {
  run_hook "$(jq -nc --arg d "$WORK/x/.claude/rules" '{session_id: "s1", cwd: $d, tool_name: "Bash", tool_input: {command: "wc -m secrets.md"}}')"
  [ -z "$output" ]
  run_hook "$(jq -nc --arg d "$WORK/project" '{session_id: "s1", cwd: $d, tool_name: "Bash", tool_input: {command: "wc -m secrets.md"}}')"
  [ "$(field permissionDecision)" = ask ]
}

@test "resolves a relative word against the directory of a preceding cd" {
  run_hook "$(jq -nc --arg d "$WORK/dotfiles" '{session_id: "s1", cwd: $d, tool_name: "Bash", tool_input: {command: "cd claude/.claude && wc -m rules/secrets.md"}}')"
  [ -z "$output" ]
  mkdir -p "$WORK/project/proj"
  : >"$WORK/project/proj/mysecret"
  run_hook "$(jq -nc --arg d "$WORK/project" '{session_id: "s1", cwd: $d, tool_name: "Bash", tool_input: {command: "cd proj && cat mysecret"}}')"
  [ "$(field permissionDecision)" = ask ]
}

@test "never exempts an exact secret name, nor a path leaving a rules directory" {
  run_hook "$(jq -nc --arg d "$WORK/project" '{session_id: "s1", cwd: $d, tool_name: "Bash", tool_input: {command: "(cd x/.claude/rules && ls) && cat .env"}}')"
  [ "$(field permissionDecision)" = ask ]
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(read_call Read "$WORK/x/.claude/rules/.env")"
  [ "$(field permissionDecision)" = ask ]
  rm -f "$RUNTIME"/claude-code-rules-*
  run_hook "$(read_call Read "$WORK/x/.claude/rules/../../my-secret.yml")"
  [ "$(field permissionDecision)" = ask ]
}

@test "defers a block that would push the context past the cap" {
  awk 'BEGIN { for (i = 0; i < 9400; i++) printf "x"; print "" }' >"$RULES/secrets.md"
  run_hook "$(read_call Read "$WORK/secret-report.pdf")"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field additionalContext) == *'rules/secrets.md'*xxxx* ]]
  [[ $(field additionalContext) != *BODY-pdf* ]]
  [[ $(field additionalContext) == *"read $RULES/pdf.md before acting on this call"* ]]
  run_hook "$(read_call Read "$WORK/secret-report.pdf")"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field additionalContext) == *BODY-pdf* ]]
}

@test "gives a deny only the reasons of the deny" {
  run_hook "$(read_call Read "$WORK/password-policy.pdf")"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field permissionDecisionReason) == *detect-pdf* ]]
  [[ $(field permissionDecisionReason) != *'user confirms'* ]]
}

@test "keeps the context and its pointers under the cap" {
  for name in pdf docx; do
    awk -v n="$name" 'BEGIN { for (i = 0; i < 8600; i++) printf "y"; print n }' >"$RULES/$name.md"
  done
  run_hook "$(bash_call 'pandoc report.docx -o report.pdf')"
  context=$(field additionalContext)
  [[ $context == *"read $RULES/docx.md before acting on this call"* ]]
  ((${#context} <= 9500))
}

@test "skips a rules file that does not exist" {
  rm "$RULES/chromium.md"
  run_hook "$(bash_call 'chromium --version')"
  [ -z "$output" ]
}

@test "keeps one marker per session" {
  run_hook "$(bash_call 'pdfinfo a.pdf')"
  run_hook "$(jq -nc '{session_id: "s2", tool_name: "Bash", tool_input: {command: "pdfinfo a.pdf"}}')"
  [[ $(field additionalContext) == *BODY-pdf* ]]
}

@test "keeps a subagent's marker apart from its parent's" {
  run_hook "$(bash_call 'pdfinfo a.pdf')"
  run_hook "$(jq -nc '{session_id: "s1", agent_id: "a1", tool_name: "Read", tool_input: {file_path: "/x/a.pdf"}}')"
  [ "$(field permissionDecision)" = deny ]
  [[ $(field additionalContext) == *BODY-pdf* ]]
  run_hook "$(jq -nc '{session_id: "s1", agent_id: "a1", tool_name: "Read", tool_input: {file_path: "/x/b.pdf"}}')"
  [ -z "$output" ]
  run_hook "$(read_call Read "$WORK/c.pdf")"
  [ -z "$output" ]
}

@test "logs each injection with its decision" {
  run_hook "$(read_call Read "$WORK/a.pdf")"
  run awk -F'\t' '{print $2 "|" $3 "|" $4}' "$STATE/claude-code/instructions.log"
  [ "$output" = "s1|inject-deny|$RULES/pdf.md" ]
}

@test "exits 0 on malformed input or an unsafe session id" {
  run_hook "not json"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  run_hook "$(jq -nc '{session_id: "a/b", tool_name: "Read", tool_input: {file_path: "/x.pdf"}}')"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  run_hook "$(jq -nc '{session_id: "s1", agent_id: "../x", tool_name: "Read", tool_input: {file_path: "/x.pdf"}}')"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

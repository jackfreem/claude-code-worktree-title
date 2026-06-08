# claude-code-worktree-title

Prefix your terminal tab with **`WT`** when a [Claude Code](https://code.claude.com)
session is running inside a **git worktree**.

Claude Code titles the terminal `✳ Claude Code`. Launch it in a linked worktree
(e.g. `claude --worktree`) and the tab looks exactly like a normal session — easy
to confuse when you have several open. This is a tiny Claude Code hook that spots a
worktree and re-titles the tab:

```
normal session    ->  ✳ Claude Code
worktree session  ->  WT ✳ Claude Code
```

## How it works

- **Worktree detection.** A linked worktree's `git rev-parse --git-dir` points
  into `.git/worktrees/<name>`, while `--git-common-dir` stays at the main `.git`.
  In a normal checkout the two are identical. Comparing them is a reliable, fast
  worktree test.
- **Setting the title.** Claude Code hooks have no direct TTY access, so the hook
  can't just `printf` an escape sequence. Instead it prints a `terminalSequence`
  JSON field and Claude Code emits the sequence on its behalf. This requires
  **Claude Code ≥ 2.1.141**.
- **Staying visible.** The hook is wired to `SessionStart`, `UserPromptSubmit`,
  and `Stop` so the `WT` title re-asserts across the session lifecycle.
- **Non-worktree sessions** emit nothing, leaving Claude Code's normal title
  untouched.

## Requirements

- Claude Code **≥ 2.1.141** (the `terminalSequence` hook field)
- `jq` and `git` on your `PATH`
- **VS Code only:** set `"terminal.integrated.tabs.title": "${sequence}"` so the
  tab actually displays the escape-sequence title (by default VS Code shows the
  process name and ignores it). Note this makes *all* tabs use the
  escape-sequence title.

## Install

1. **Drop in the hook script:**

   ```sh
   mkdir -p ~/.claude/hooks
   curl -fsSL https://raw.githubusercontent.com/jackfreem/claude-code-worktree-title/main/wt-terminal-title.sh \
     -o ~/.claude/hooks/wt-terminal-title.sh
   chmod +x ~/.claude/hooks/wt-terminal-title.sh
   ```

2. **Register the hooks** by merging the `hooks` block from
   [`settings.snippet.json`](./settings.snippet.json) into your
   `~/.claude/settings.json` (keep any existing hooks — merge, don't overwrite):

   ```json
   "hooks": {
     "SessionStart":     [ { "hooks": [ { "type": "command", "command": "bash ~/.claude/hooks/wt-terminal-title.sh" } ] } ],
     "UserPromptSubmit": [ { "hooks": [ { "type": "command", "command": "bash ~/.claude/hooks/wt-terminal-title.sh" } ] } ],
     "Stop":             [ { "hooks": [ { "type": "command", "command": "bash ~/.claude/hooks/wt-terminal-title.sh" } ] } ]
   }
   ```

3. **VS Code users:** add to `settings.json`:

   ```json
   "terminal.integrated.tabs.title": "${sequence}"
   ```

4. Start a fresh session in a worktree (`claude --worktree`) — the tab should read
   `WT ✳ Claude Code`.

## Customize

- **Change the label** without editing the script:

  ```sh
  export CLAUDE_WT_TITLE="🌳 worktree"
  ```

- **Show the worktree's folder name instead** — replace the last two lines of the
  script with:

  ```sh
  name=$(basename "$(git rev-parse --show-toplevel)")
  seq=$(printf '\033]0;WT %s\007' "$name")
  jq -nc --arg seq "$seq" '{terminalSequence: $seq}'
  ```

## Caveats

- If Claude Code re-sets its own title while it's actively working, `WT` may
  briefly disappear between hook events. If you notice that, add a `PostToolUse`
  entry pointing at the same script so it re-asserts after every tool call.
- Allowed escape sequences are limited to OSC `0`/`1`/`2`/`9`/`99`/`777` and BEL;
  anything else in `terminalSequence` is ignored by Claude Code.

## License

MIT — see [LICENSE](./LICENSE).

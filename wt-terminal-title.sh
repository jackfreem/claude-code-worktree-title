#!/usr/bin/env bash
#
# wt-terminal-title.sh — prefix the terminal tab title with "WT" when a
# Claude Code session is running inside a git worktree.
#
# Claude Code sets the terminal title to "✳ Claude Code". When you launch it in
# a linked git worktree (e.g. `claude --worktree`), the tab looks identical to a
# normal session, which is easy to mix up. This hook detects a worktree and
# re-titles the tab so you can tell worktree sessions apart at a glance:
#
#     normal session   ->  ✳ Claude Code
#     worktree session ->  WT ✳ Claude Code
#
# It runs as a Claude Code hook. Hooks have no direct TTY access, so the title is
# emitted through the `terminalSequence` JSON field rather than written to the
# terminal. Wire it to SessionStart + UserPromptSubmit + Stop so the title
# re-asserts across the session lifecycle (see settings.snippet.json / README).
#
# Non-worktree sessions emit nothing, leaving Claude Code's normal title alone.
#
# Requirements:
#   - Claude Code >= 2.1.141   (the `terminalSequence` hook field)
#   - jq, git
#   - VS Code users: set  "terminal.integrated.tabs.title": "${sequence}"
#     so the OSC-set title is displayed in the tab.
#
# Customize the label without editing this file:  export CLAUDE_WT_TITLE="..."

label="${CLAUDE_WT_TITLE:-WT ✳ Claude Code}"

input=$(cat)                                          # hook JSON arrives on stdin
dir=$(jq -r '.cwd // empty' <<<"$input" 2>/dev/null)  # the session's cwd
[ -n "$dir" ] && cd "$dir" 2>/dev/null

# A linked worktree's --git-dir differs from its --git-common-dir; in a normal
# checkout the two are identical.
gd=$(git rev-parse --git-dir 2>/dev/null)            || exit 0   # not a git repo
common=$(git rev-parse --git-common-dir 2>/dev/null) || exit 0
[ "$gd" = "$common" ] && exit 0                       # not a worktree -> leave title

# OSC 0 sets the window/icon title; \033 = ESC, \007 = BEL terminator.
seq=$(printf '\033]0;%s\007' "$label")
jq -nc --arg seq "$seq" '{terminalSequence: $seq}'

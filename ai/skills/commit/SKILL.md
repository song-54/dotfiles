---
name: commit
description: "Create consistently formatted Git commits while recording human and AI-agent responsibility: preserve the user's configured identity as committer, credit the primary implementer as author, use Co-authored-by for additional implementers and Managed-by for management, and format subjects by action and optional scope. Use when creating commits with agent attribution, documenting multi-agent contributions, amending agent metadata, or rewriting recent commits to add or correct author, subject, and trailer records."
---

# Git Agent Attribution

Attribute commits without replacing human responsibility: keep the configured Git user as committer and record only agents that materially contributed to the commit.

## Apply the attribution policy

1. Inspect the worktree, current branch, staged scope, recent commits, upstream, and configured identity.
2. Preserve `git config user.name` and `git config user.email` as committer. Do not set `GIT_COMMITTER_NAME`, `GIT_COMMITTER_EMAIL`, or `--reset-author`.
3. Identify the harness that runs the agent. Use the lowercase platform name as `{harness}`; for example, use `codex` when the agent runs in Codex, or `claude-code` when it runs in Claude Code. If the harness is unavailable, ask the user instead of inventing it.
4. Use the agent that directly implemented the main part of the committed code or artifact as the single author. When implementation was delegated, credit the actual implementer. Planning, review, integration, and running Git commands alone do not qualify an agent for authorship.

   ```text
   {model}-{reasoning_effort}@{harness} <{harness}@agent.invalid>
   ```

   Resolve each identity separately. For a delegated agent, use its own session metadata or the confirmed model and effort of the agent configuration used for that run. Never substitute the parent session's identity. If evidence is missing or ambiguous, ask the user. The current-session lookups below identify only the current agent.

   Use the real model identifier and reasoning effort available in the current environment, normalized to lowercase and joined with hyphens—for example, `gpt-5.6-sol-high@codex` when running in Codex. Never omit the reasoning effort when it is available. If the model identifier already includes the effort suffix, do not append it again.

   When the harness is Codex, resolve both values from the current session record in `~/.codex/state_5.sqlite` instead of relying on the model's self-identification. Codex exposes the current session ID as `CODEX_THREAD_ID`; query the matching `threads.id` row read-only:

   ```bash
   sqlite3 -readonly "$HOME/.codex/state_5.sqlite" \
     -cmd ".parameter init" \
     -cmd ".parameter set :thread_id $CODEX_THREAD_ID" \
     'SELECT model, reasoning_effort FROM threads WHERE id = :thread_id;'
   ```

   Treat the returned `model` and `reasoning_effort` columns as authoritative for the current Codex session. If `CODEX_THREAD_ID` is unavailable, the database cannot be read, no matching row exists, or either value is null or empty, ask the user instead of inventing it.

   When the harness is Claude Code, resolve both values from the current session transcript instead of relying on the model's self-identification. Claude Code exposes the current session ID as `CLAUDE_CODE_SESSION_ID` and stores the transcript as a JSONL file under `~/.claude/projects/`; read the `model` and `effort` fields recorded on the latest assistant message:

   ```bash
   transcript=$(find "$HOME/.claude/projects" -name "$CLAUDE_CODE_SESSION_ID.jsonl" 2>/dev/null | head -1)
   grep '"type":"assistant"' "$transcript" | tail -1 | grep -o '"model":"[^"]*"\|"effort":"[^"]*"'
   ```

   Treat the returned `model` and `effort` values as authoritative for the current Claude Code session; the latest assistant message reflects any mid-session `/model` change, whereas `~/.claude/settings.json` only holds the startup default. The environment variable `CLAUDE_EFFORT`, when set, may be used to cross-check the effort value. For example, `model` `claude-fable-5` with `effort` `high` yields the author identity `claude-fable-5-high@claude-code <claude-code@agent.invalid>`. If `CLAUDE_CODE_SESSION_ID` is unavailable, no matching transcript file exists, or either value is missing, ask the user instead of inventing it.

   For other harnesses, use the values made available by that environment; if either value is unavailable, ask the user.
5. Credit material contributions by other identities using these trailers.
   - `Co-authored-by` credits each additional agent that directly implemented code or artifact changes retained in the commit.
   - `Managed-by` is the local convention for an agent that guided the work. Consolidate planning, design, delegation, implementation guidance, review, testing, and integration under one such trailer per manager. Do not add separate review or testing trailers for that work.
   - A manager who also implemented additional committed changes receives both trailers. For example, if Sol wrote all the code and Astra designed, reviewed, and tested it, use Sol as author and only `Managed-by` for Astra. If Astra also implemented a retained fix, add `Co-authored-by` for Astra.
   - For independent contributions outside management, retain the applicable `Reviewed-by`, `Tested-by`, `Reported-by`, `Suggested-by`, or `Helped-by` trailers.
6. Prefer one commit per agent when contributions are cleanly separable. For a shared commit, choose the primary implementer by the substance of the retained work.
7. Compare identities by the full `{model}-{reasoning_effort}@{harness}` identifier. Omit all trailers matching the author, even for separate agent instances. Deduplicate each remaining role and identity pair.
8. Verify the resulting author, committer, subject, and trailers with `git log`.

Do not credit an agent merely because it was spawned, consulted, or listed. Credit only contributions used in the committed result.

## Format the commit subject

Format a commit subject as:

```text
{action}: {scope}: {message}
```

- Derive `scope` from the staged change, using the narrowest recognizable scope name such as `tui`, `core`, or `app-server`.
- Omit `scope` when the change is cross-cutting, spans a broad scope, or is general:

  ```text
  {action}: {message}
  ```

- Use a concise lowercase `action` that classifies the change, such as `fix`, `improve`, `docs`, `feat`, `test`, `refactor`, `build`, `ci`, or `chore`.
- Write `message` as a concise summary of the committed change.

Examples:

```text
fix: tui: preserve selection after refresh
improve: core: reuse MCP client sessions
docs: explain remote executor setup
```

## Format trailers

Use standard co-author trailers for agents that directly produced committed content:

```text
Co-authored-by: {model}-{reasoning_effort}@{harness} <{harness}@agent.invalid>
```

Use `{harness}@agent.invalid` for every agent author and trailer identity, where `{harness}` is the platform running the agent. In Codex, use `codex@agent.invalid`; in Claude Code, use `claude-code@agent.invalid`. Distinguish agents by the `{model}-{reasoning_effort}@{harness}` display name rather than by email. Use the following formats for management and independent contributions.

```text
Managed-by: gpt-6.2-astra-high@codex <codex@agent.invalid>
Reviewed-by: o3-high@codex <codex@agent.invalid>
Tested-by: gpt-5.6-terra-medium@codex <codex@agent.invalid>
Reported-by: o4-mini-high@codex <codex@agent.invalid>
```

Add trailers with repeated `--trailer` options when possible so Git formats them correctly.

Do not use custom `Agent-*` trailers. Do not add `Signed-off-by` unless the user explicitly requests the certification required by the project's DCO or contribution policy.

## Create a new attributed commit

Confirm the staged files contain only the intended change, then commit without overriding the committer:

```bash
git commit \
  --author="gpt-5.6-sol-high@codex <codex@agent.invalid>" \
  --trailer="Co-authored-by: o3-high@codex <codex@agent.invalid>" \
  --trailer="Managed-by: gpt-6.2-astra-high@codex <codex@agent.invalid>" \
  -m "feat: tui: describe the change"
```

Omit trailers that do not apply. The example assumes a primary implementer, an additional implementer, and a manager.

## Amend or rewrite attribution

When changing attribution, preserve the committed tree, subject, unrelated message text, and unrelated trailers. Replace obsolete role trailers when the requested attribution changes. Use `--no-edit` only for an author-only correction, as in this example.

```bash
git commit --amend --only --no-edit \
  --author="gpt-5.6-sol-high@codex <codex@agent.invalid>"
```

For multiple recent commits:

1. Confirm the exact commit range and ensure the worktree is clean.
2. Check whether the commits have an upstream or were pushed.
3. Warn that rewriting changes commit hashes and invalidates signatures.
4. Rewrite only the requested commits, preserving messages and content.
5. Never force-push unless the user explicitly requests it; use `--force-with-lease` rather than `--force` when authorized.

## Verify

Inspect both identities and the full message after committing or rewriting:

```bash
git log -1 --format='commit %H%nauthor: %an <%ae>%ncommitter: %cn <%ce>%nsubject: %s%n%n%b'
git status --short --branch
```

The expected result is:

- Author: primary implementer's full model-and-effort identity
- Committer: configured human Git identity
- Subject: `{action}: {scope}: {message}`, or `{action}: {message}` when scope is omitted
- Body: preserved message text and applicable role trailers, including `Managed-by` when warranted
- Worktree: unchanged except for the requested commit operation

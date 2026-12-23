---
name: commit
description: "Executes the two-commit Git progression and changelog workflow: inspects staged changes and authorised test metadata from setup/keylogger/Windows/logs/, asks the user for a commit message, commits staged changes as the primary commit, prepends a progression entry (Progression Summary and Keylogger Report) to CHANGELOG.md via the existing helper script, creates a separate changelog commit, and pushes both commits to origin."
---

# Commit Progression Workflow

Implements the college two-commit Git progression workflow when invoked (e.g., via `/commit`):
1. **Primary commit (`<new_commit>`)**: Commits only the user's already-staged changes using their chosen commit message.
2. **Separate changelog commit (`<new_changelog_commit>`)**: Prepends a 3–4 line Progression Summary and a 2–4 line Keylogger Report to `CHANGELOG.md` and commits `CHANGELOG.md` separately as `docs(changelog): record progression for <new_commit>`.
3. **Push to remote**: Pushes both commits to `origin` (never force-push).

Commit chain across runs:
`<old_commit_a> --> <old_changelog_commit_a> --> <new_commit> --> <new_changelog_commit>`

---

## Core Guardrails

- **Never stage user files automatically.** Only commit files that are already staged by the user. (The only file staged by this workflow is `CHANGELOG.md` in Step 6 for its dedicated changelog commit.)
- **Always ask for the commit message before committing** and wait for the user's reply.
- **Never fabricate commit information or keylogger reports.** Report only real Git hashes, timestamps, filenames, and diff facts observed from commands.
- **Authorised metadata only in Keylogger Reports.** When inspecting `setup/keylogger/Windows/logs/`, use only authorised test metadata (such as log filename, file size, modification timestamp/session window, and keylogger status metadata) and high-level alignment with the staged work—**never reproduce captured keystrokes**. If no `.log` file exists or the newest `.log` file is empty, state that plainly rather than inventing content.
- **Never force-push.** Never commit secrets or `android/local.properties`.

---

## Step-by-Step Workflow

### Step 1: Pre-Flight Gate Check (Staged Files)
Run:
```bash
git diff --cached --name-only
```
If nothing is staged, **stop immediately** and ask the user to stage files with `git add` first. Do not stage files automatically.

### Step 2: Resolve Previous Hashes & Inspect Changes & Keylog Metadata
1. Resolve `<old_commit_a>` and `<old_changelog_commit_a>` from `HEAD` (and `HEAD~1` if `HEAD` is a `docs(changelog):` or `chore(changelog):` commit, or if `HEAD` has no commits yet note `None (Initial Commit)`).
2. Inspect staged changes with `git diff --cached --stat` and `git diff --cached`.
3. Inspect only authorised test metadata for the newest `.log` file in `setup/keylogger/Windows/logs/` (e.g., filename, byte size, modification timestamp, and whether it is empty or active—without reproducing any captured keystrokes). If no `.log` file exists or it is empty, note that clearly.

### Step 3: Prompt for Commit Message (Required)
List the staged files briefly and ask:
*"What commit message would you like to use for this commit?"*
Wait for the user's reply before running any commit command.

### Step 4: Create Primary Commit (`<new_commit>`)
1. Ensure `CHANGELOG.md` is unstaged so it stays in its own separate commit:
   ```bash
   git reset HEAD CHANGELOG.md
   ```
2. Commit the staged files using the exact message provided by the user:
   ```bash
   git commit -m "<user_commit_message>"
   ```
3. Capture `NEW_HASH` (`git rev-parse --short=7 HEAD`) and the current IST timestamp (`YYYY-MM-DD HH:MM:SS IST`).

### Step 5: Prepend Progression Entry to `CHANGELOG.md` (Helper Script)
Run the preserved helper script at `setup/.agents/skills/commit-progression-changelog-builder/scripts/update_changelog.py` from the repository root:
```bash
python setup/.agents/skills/commit-progression-changelog-builder/scripts/update_changelog.py \
  --changelog CHANGELOG.md \
  --from-git \
  --keylog-dir setup/keylogger/Windows/logs \
  --summary "<3-4 line plain-English summary of actual staged changes>" \
  --keylog-comparison "<2-4 line report using authorised test metadata only, no captured keystrokes>" \
  --auto-commit \
  --auto-push
```

If running the steps manually instead of `--auto-commit --auto-push`, prepend the entry directly below the `---` divider under `# Changelog` using this exact structure:

```markdown
## [<new_commit>] - <YYYY-MM-DD HH:MM:SS IST>

- **Progression**: `<old_commit_a>` --> `<new_commit>`
- **Old Commit Hash**: `<old_commit_a>`
- **New Commit Hash**: `<new_commit>`
- **Timestamp (IST)**: `<YYYY-MM-DD HH:MM:SS IST>`
- **Commit Message**: `<user_commit_message>`

### Progression Summary
<3 to 4 simple, plain-English lines summarizing what actually changed.>

### Keylogger Report
<2 to 4 simple, plain-English lines summarizing authorised keylogger test metadata from setup/keylogger/Windows/logs/ without reproducing captured keystrokes.>

---
```

*(If a prior changelog commit `<old_changelog_commit_a>` exists, format Progression as `` `<old_commit_a>` --> `<old_changelog_commit_a>` --> `<new_commit>` `` and Old Commit Hash as `` `<old_commit_a>` (changelog commit: `<old_changelog_commit_a>`) ``.)*

### Step 6: Create Separate Changelog Commit (`<new_changelog_commit>`)
*(Handled automatically if `--auto-commit` was passed to `update_changelog.py`.)*
```bash
git add CHANGELOG.md
git commit -m "docs(changelog): record progression for <new_commit>"
```

### Step 7: Push to Remote
*(Handled automatically if `--auto-push` was passed to `update_changelog.py`.)*
```bash
git push -u origin HEAD
```
Report the verified primary commit hash, changelog commit hash, remote push status, and the added `CHANGELOG.md` section to the user.

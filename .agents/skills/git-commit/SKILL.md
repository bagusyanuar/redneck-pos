---
name: git-commit
description: >-
  Create well-structured, context-split Git commits following Conventional
  Commits with changelog descriptions, pre-commit safety/quality checks, and
  mandatory y/n user confirmation for redneck_pos. Use when the user asks to
  commit changes, write a commit message, or review staged/unstaged diffs before
  committing.
---

# Git Commit

Create clean, atomic, context-separated commits tailored to `redneck_pos`, always previewing the split plan and changelogs for explicit `y/n` confirmation before committing.

## Commit Message Format (Conventional Commits)

```text
<type>(<scope>): <short imperative summary>

- <changelog item 1: what changed and why>
- <changelog item 2: key behavior, edge case, or verification note>
```

### Allowed Types
- `feat`: New user-facing feature or capability
- `fix`: Bug fix
- `refactor`: Code restructuring without behavior change
- `style`: Formatting, lint, or UI polish only
- `test`: Adding or updating unit/widget tests
- `docs`: Documentation, rules, or skills updates
- `build`: Gradle, dependencies (`pubspec.yaml` / `pubspec.lock`), or build config
- `chore`: Tooling, `.gitignore`, hooks, or maintenance

### Common Scopes
- POS feature modules: `catalog`, `cart`, `orders`, `open-bills`, `inventory`, `printer`, `auth`, `reports`
- Core/shared modules: `core`, `db`, `sync`, `entitlements`, `theme`, `widgets`, `routing`, `di`
- Platform/tooling: `android`, `deps`, `git`, `skills`, `rules`

### Writing Rules
- **Subject line:** lowercase, imperative mood ("add", "fix", "update", not "added"), no trailing period, max ~72 characters.
- **Changelog body:** 1–5 concise bullet points describing **what** changed and **why** (clear enough to serve as release/changelog notes, not just repeating filenames).
- **Split by context:** Never bundle unrelated changes (e.g., `build(deps)` + `docs` + `feat` + `fix` + `chore`) into one monolithic commit. Group files into separate logical commits by change type and scope.

## Step-by-Step Procedure

### 1. Inspect Repository State & Diffs
Run:
```bash
git status
git diff --stat
```
Inspect modified/untracked files carefully:
- Ensure **no** secrets, `.env` files, keystores (`*.jks`, `*.keystore`), or ignored/generated artifacts (e.g., `graphify-out/`, `build/`) are included.
- If a single file contains changes from two distinct contexts, note it explicitly to the user (propose hunk splitting or assign it to the dominant context).

### 2. Pre-Commit Verification (when Dart/Flutter files changed)
If any `.dart` files or `pubspec.yaml` were modified:
```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
Do not propose or execute commits with broken formatting, analyzer errors, or failing tests unless the user explicitly asks for a WIP commit.

### 3. Plan Context-Split Commits & Draft Changelogs
Group the pending files into an ordered list of atomic commits (e.g., `chore`/`build` → `docs` → `refactor` → `feat`/`fix` → `test`, or keep tightly coupled unit/widget tests with their `feat` when appropriate).

Present the full plan to the user:
- Total number of proposed commits (`Commit 1`, `Commit 2`, ...)
- Exact file list per commit
- Proposed `<type>(<scope>): <subject>` and **changelog description bullets** for each commit
- Verification check results

### 4. Mandatory User Confirmation (`y/n`)
**Always** ask the user explicitly for confirmation before staging (`git add`) or committing (`git commit`):
> *"Apakah rencana split commit dan deskripsi changelog di atas sudah sesuai? (y/n)"*

- Wait for an explicit `y` / approval.
- If the user replies `n` or requests adjustments (e.g., merge/split commits, rename scope, edit changelog), revise the plan and confirm again before executing.

### 5. Stage & Execute Commits Sequentially
After user confirmation, execute each planned commit in order using explicit file paths (never blind `git add -A` when untracked/unrelated files exist):
```bash
git add <commit_1_files>
git commit -m "<subject_1>" -m "<changelog_body_1>"

git add <commit_2_files>
git commit -m "<subject_2>" -m "<changelog_body_2>"
```
Verify the resulting history and working tree:
```bash
git log -n <commit_count> --stat
git status
```

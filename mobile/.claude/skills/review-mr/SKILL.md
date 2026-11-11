---
name: review-mr
description: Review a merge request (a branch diff against its base, main by default) against each touched service's docs/conventions.md. Scores six dimensions (test coverage, architecture, code style, API style, security, migration safety) and gives a verdict of Approve, Approve with comments, Request changes or Block.
argument-hint: "[branch] [base] (defaults: current branch, main)"
disable-model-invocation: true
allowed-tools: Read, Grep, Glob, Bash(git *), Bash(npm *), Bash(npx *), Bash(flutter *), Bash(dart *)
---

# Review MR

Review the diff of a branch against its base. `$ARGUMENTS` is `[branch] [base]`: the branch defaults to the current branch, the base to `main`. Pass a base for a branch stacked on another unmerged branch. The review is read-only: never edit, commit or push code in the branch under review.

The scoring rules live in [rubric.md](rubric.md). The rules being checked live in each service's `docs/conventions.md`. Never review from memory of a conventions file: read it in every run, since it changes.

## 1. Collect the diff

1. Resolve the target and base from `$ARGUMENTS`. If the target is the base, stop and say there is nothing to review.
2. Run `git fetch` only if a branch doesn't exist locally; never pull or change the current checkout.
3. Collect:
   - commits: `git log --oneline <base>..<target>`
   - changed files: `git diff --stat <base>...<target>`
   - the diff: `git diff <base>...<target>`
4. Group the changed files by service: the first path segment (`web/`, `api/`, `mobile/`). Files at the repository root form their own group.
5. Skip files that aren't reviewed line by line: lockfiles (`package-lock.json`, `pubspec.lock`; checked only through the migration-safety rules), generated folders (`.next/`, `.next-docs/`, `coverage/`, `node_modules/`, `.dart_tool/`, `build/`) and generated Dart files (`*.g.dart`, `*.freezed.dart`; checked only through DART-6).

## 2. Load each service's conventions

For each touched service, read `<service>/docs/conventions.md`, including its **Review configuration** section:

- **Checks**: the commands to run and when.
- **Dimensions**: which rule IDs belong to which review dimension.
- **Critical rules**: rule IDs that are always 🔴 Critical.

If a service has no `docs/conventions.md`, don't invent rules for it. Review its changes only for Security and Migration safety using general judgment (findings tagged `no-rule`), and say in the report that the service has no conventions.

## 3. Run the checks

Run each service's checks from its folder, in the order listed, and record pass/fail with the relevant output lines.

- If the target is the current branch and `git status --porcelain` is empty, run the checks in place.
- Otherwise run them in a temporary worktree so the user's checkout is never touched:
  `git worktree add <scratchpad>/review-<branch> <target>`, then remove it with `git worktree remove --force` when done, even if a check failed.
- A check that can't run (e.g. no network for `npm ci`) is reported as "not run" with the reason, never as passed.

For coverage, report the numbers for the changed source files only, not the whole project.

## 4. Review each dimension

Go through the diff once per dimension in rubric.md, checking the rule IDs the service maps to that dimension. Read the full changed files, not only the hunks, when a rule depends on context (layering, imports, what a function is used for).

Each finding has:

- **Severity**: 🔴 Critical, 🟠 Major, 🟡 Minor or ⚪ Nit (rubric.md §1).
- **Rule**: the rule ID it breaks, or `no-rule`.
- **Location**: `path:line` from the repository root.
- **Problem**: one sentence.
- **Fix**: one sentence, concrete.

Rules:

- Only report problems introduced or touched by this diff. Pre-existing issues in unchanged lines are left out, unless the diff makes them worse.
- A real bug (wrong behavior, crash, data loss) is at least 🟠 Major even without a rule; file it under the dimension it belongs to.
- Other `no-rule` findings are at most 🟡 Minor, except Security findings, which use their real severity. Each `no-rule` finding also goes into "Convention gaps" in the report.
- A failing check is a finding: build or type check failing is 🔴 Critical (GEN-2); lint or tests failing is 🟠 Major (GEN-2). A high or critical `npm audit` result for a dependency added or upgraded in this diff is a 🟠 Major Security finding.

## 5. Verify the findings

Before reporting, re-read the code around every finding and drop it if:

- the rule doesn't apply there (e.g. a `fetch` inside `src/lib/http/`, which HTTP-1 allows);
- the code already handles it elsewhere in the diff;
- the MR description or a code comment justifies a SHOULD rule deviation, as the conventions allow.

Never invent line numbers; cite only lines you have read.

## 6. Score and decide

Apply rubric.md: score each dimension from its findings (§2), compute the overall score (§3), then the verdict (§4). The verdict comes from the verdict rules, not from the overall score.

## 7. Report

Print the report in this format, omitting empty severity sections:

```markdown
## MR review: <target> → <base>

**Verdict:** <⛔ Block | 🔁 Request changes | ✅ Approve with comments | ✅ Approve> · **Score:** <n>/100
<one sentence: the main reason for the verdict>

**Services:** web (conventions: web/docs/conventions.md) · <commits> commits · <files> files changed

| Dimension | Score | Findings |
|---|---|---|
| Security | 5/5 | — |
| Architecture | 3/5 | 1 🟠 |
| Test coverage | 4/5 | 2 🟡 |
| API style | 5/5 | — |
| Migration safety | N/A | Not touched |
| Code style | 4/5 | 1 🟡, 2 ⚪ |

**Checks:** lint ✅ · types ✅ · tests ✅ (24 passed) · build ✅ · audit — (no dependency changes)
**Coverage of changed files:** src/features/cart/cart.ts 100% · src/features/cart/cart-service.ts 60%

### 🔴 Critical
1. **[GEN-4]** `web/src/lib/http/index.ts:7`: An API key is committed in code.
   **Fix:** Read it from a server-only environment variable and rotate the leaked key.

### 🟠 Major
### 🟡 Minor
### ⚪ Nit

### Convention gaps
- <a `no-rule` finding worth turning into a rule, with a suggested rule text>

### What's good
- <one or two things the MR does well, if any>
```

End the report there. Don't offer to fix the findings unless the user asks.

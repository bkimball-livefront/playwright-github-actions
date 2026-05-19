# qa-review

A Claude Code skill that audits test coverage for a codebase or pull request, produces a traceability matrix of gaps, and writes the missing tests on demand.

---

## What it does

Given a repo or PR, the skill:

1. Detects the stack and test framework automatically
2. Identifies the files with the most significant coverage gaps, prioritizing auth, payments, core data, API boundaries, and security domains
3. Produces a traceability matrix — gap level, risk, whether existing tests are shallow, and which unit/E2E/security/edge-case/manual scenarios are missing
4. Proposes concrete, actionable scenarios — not generic suggestions
5. Writes the missing tests on request, one at a time or in batches, matching the existing test conventions of the repo

---

## How to invoke

Just talk to Claude Code naturally. All of these trigger the skill:

```
/qa-review https://github.com/org/repo
/qa-review https://github.com/org/repo/pull/42
is this PR ready to ship?
what tests are missing from this branch?
audit coverage on the auth module
```

---

## Three modes

### Repo audit

Triggered by a local path or bare repo URL. Analyzes the 4–6 highest-risk files across the codebase. Interactive — proposes scenarios, waits for you to choose which ones to implement.

### PR mode

Triggered by a PR URL, branch name, or "is this ready to ship?" Scoped strictly to the diff — every changed source file is analyzed. Adds a **Regression Risk** section that identifies existing tests that reference the changed files and may need updating.

### CI mode

Triggered by appending `--ci` to the prompt, or by setting `QA_CI=true` in the environment. Designed for GitHub Actions. Behaves like PR mode but:

- Skips all interactivity
- Never writes tests
- Posts the full matrix as a PR comment automatically
- Exits with a failure signal if critical gaps are found, which can block merges via branch protection rules

See [CI setup](#ci-setup) below.

---

## The output

### Traceability matrix

| #   | File                                      | Gap          | Risk   | Shallow? | Unit       | E2E                     |
| --- | ----------------------------------------- | ------------ | ------ | -------- | ---------- | ----------------------- |
| 1   | `src/graphql/client.ts`                   | **critical** | high   | —        | ❌ none    | ❌ none                 |
| 2   | `src/app/article/[id].tsx`                | yes          | medium | —        | ❌ none    | ⚠️ missing Maestro flow |
| 3   | `src/features/homepage/homepage-model.ts` | no           | medium | —        | ✅ 2 tests | ❌ none                 |

**Gap levels:**

- `critical` — zero coverage on auth, payments, security, core data, or API boundaries
- `yes` — meaningful gap in a non-critical domain
- `no` — adequate coverage (test quality still checked — see Shallow below)

**Shallow flag:** a file technically has tests but they're misleading. Set when two or more of these are true: fewer than 3 distinct assertions, only happy-path tests, no mocks for external dependencies, no error-state tests.

### Per-file scenario blocks

For each file with a gap, the skill generates scenarios grouped by category:

- **Unit** — functional coverage: happy path, error paths, boundary conditions
- **E2E** — for UI and API files only; checks existing Playwright/Cypress/Maestro/Detox/XCUITest/Espresso/Appium coverage first
- **Security** — for auth, payments, permissions, and API boundary files: token replay, IDOR, privilege escalation, payment idempotency, etc.
- **Edge cases** — unexpected user flows: out-of-order actions, back-button mid-flow, double submissions, race conditions
- **Manual** — things automation can't cover: visual correctness, timing, third-party integrations, accessibility, exploratory

Each scenario is tagged `high` (writable from source alone) or `review` (needs additional context, with the specific missing piece named).

### Write This First table

After the full matrix, the skill surfaces the top 3–5 scenarios ranked by: critical gap > yes gap, high confidence > review, security > edge cases > unit > E2E.

### Interactive HTML report

After any analysis, ask for an HTML report:

> "Generate an interactive HTML report"

The report opens in the browser with a checklist of every scenario. Check the ones you want, choose an action type (create PR / apply fixes / explain), set a branch name, and copy a ready-to-paste Claude prompt that implements exactly those fixes.

---

## Writing tests

Once the skill proposes scenarios, point at what you want written:

```
write row 1
write the timeout test for graphql/client.ts
write all high-confidence unit tests
```

The skill will:

- Read the source file before writing (never guesses signatures)
- Append to existing test files rather than replacing them
- Match the existing test framework, mock style, and file layout of the repo
- Keep each test under 30 lines
- Flag assumptions with a single comment when context is ambiguous

Supported frameworks: **Jest, Vitest, pytest, JUnit/Kotlin, Espresso, Jetpack Compose, XCUITest, Maestro, Playwright, Cypress, Go test, Flutter/Dart**.

---

## CI setup

The skill ships with a GitHub Actions workflow that runs CI mode automatically on labeled PRs. When a reviewer adds the `qa-review` label to a PR, the action analyzes the diff, checks existing coverage, and posts a traceability matrix comment with a verdict: **READY**, **NEEDS TESTS**, or **NEEDS MANUAL VERIFICATION**. The label is removed automatically when the review finishes.

The workflow can also be triggered manually from **Actions → QA Review → Run workflow**, entering the PR number directly — no label required.

The template is included with the skill at `references/qa-ci-workflow.yml`.

**Setup steps:**

**1. Add the workflow file.** Copy `references/qa-ci-workflow.yml` to `.github/workflows/qa-review.yml` in your repo. No edits are required to get started — see [Customizing the prompt](#customizing-the-prompt) below to tailor it to your stack.

**2. Add Claude Code permissions.** Create `.claude/settings.local.json` in your repo with the allowlist below. This grants Claude permission to run the `gh` CLI commands it needs to read the PR and post the comment:

```json
{
  "permissions": {
    "allow": [
      "Bash(git *)",
      "Bash(gh pr diff *)",
      "Bash(gh pr view *)",
      "Bash(gh pr comment *)",
      "Bash(gh pr list *)",
      "Bash(gh pr checks *)",
      "Bash(gh issue view *)",
      "Bash(gh issue list *)",
      "Bash(gh run view *)",
      "Bash(gh run list *)",
      "Bash(gh repo view *)",
      "Bash(find . *)"
    ]
  }
}
```

> **Important:** The workflow restores `.claude` from the default branch for security, so this file must be merged to your default branch before the workflow will work correctly.

**3. Add the OAuth token secret.** The workflow authenticates with Claude using your Claude Code OAuth token. On macOS, you can extract it from Keychain and set the secret in one step (replace `owner/repo` with your repo):

```bash
security find-generic-password -s "Claude Code-credentials" -w | \
  python3 -c "import json,sys; print(json.load(sys.stdin)['claudeAiOauth']['accessToken'])" | \
  gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo owner/repo
```

Verify it was set under **Settings → Secrets and variables → Actions → `CLAUDE_CODE_OAUTH_TOKEN`**.

> **Troubleshooting:** If the workflow fails with `Header '14' has invalid value`, the secret contains a trailing newline — re-run the command above to replace it with the correct single-line value.

**4. Create the `qa-review` label.** Create it through the UI (**Issues → Labels → New label**, named exactly `qa-review`) or via CLI:

```bash
gh label create qa-review --repo owner/repo --description "Trigger Claude QA review" --color 0075ca
```

**5. (Optional) Gate merges on the verdict.** Add the `qa-review` job as a required status check in branch protection rules to block merges when critical gaps are found.

---

## Customizing the prompt

The prompt in `qa-review.yml` works for any repo out of the box, but you can tailor it to your stack. Look for the `prompt:` block in the workflow and add context like:

- Your test framework (Jest, Cypress, Playwright, etc.)
- Specific directories to focus on
- Coverage thresholds or team conventions
- Types of tests you care about (unit, integration, E2E, accessibility, etc.)

Example addition:

```yaml
prompt: |
  You are a QA engineer reviewing a React + Playwright repo.
  Unit tests are in `src/**/*.test.tsx`, E2E tests are in `tests/specs/`.
  ...
```

---

## Supported stacks (auto-detected)

**Languages:** TypeScript, JavaScript, Python, Kotlin/Android, Swift/iOS, Go, Rust, Flutter/Dart

**Test frameworks:** Jest, Vitest, pytest, JUnit, Espresso, Jetpack Compose UI Testing, XCUITest, Playwright, Cypress, Go test, Flutter test

**E2E / mobile:** Maestro, Detox, XCUITest, Espresso, Appium (+ WebDriverIO), Playwright, Cypress

**Build tools:** npm, Yarn, pnpm, Gradle, Cargo, pip, go

---

## Configuration

The skill currently has minimal formal configuration.

**`--ci` flag** — appending `--ci` to the prompt (or setting `QA_CI=true`) activates CI mode.

**Natural language** — you can direct the analysis inline: "focus only on the auth module", "skip the generated directory", "treat all files under `src/payments/` as critical".

A `.qa-review` config file for path exclusions and custom critical-path overrides is planned but not yet implemented.

---

## What it will not do

- Write tests in bulk on first pass — it always proposes first
- Push branches or open PRs without explicit confirmation (CI mode posting a comment is the exception)
- Pad scenario counts with generic suggestions
- Mark a file as covered without reading the actual test file
- Call any external API — it works entirely from the repo source

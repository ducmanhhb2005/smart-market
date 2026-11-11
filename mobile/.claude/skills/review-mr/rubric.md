# Review rubric

Shared by every service. What a rule says comes from the service's `docs/conventions.md`; how findings are scored comes from here.

## 1. Severity

| Severity | Meaning | Default for |
|---|---|---|
| 🔴 **Critical** | Must not merge in any form; needs a security or lead review, not only a fix | Rules listed under the service's **Critical rules**; build or type check failing; a leaked secret, an XSS hole, or an auth bypass, rule or not |
| 🟠 **Major** | Must be fixed before merging | Breaking a MUST rule; a real bug; lint or tests failing |
| 🟡 **Minor** | Should be fixed; acceptable with a reason | Breaking a SHOULD rule; `no-rule` code-health issues |
| ⚪ **Nit** | Optional polish | Wording, naming taste, small simplifications |

When a finding fits two severities, use the higher one and explain why in the problem sentence.

## 2. Dimension score (0–5)

The score comes from the findings in that dimension, so two reviews of the same diff get the same score:

| Score | Findings in the dimension |
|---|---|
| 5 | None, or Nits only |
| 4 | Minors (and Nits) only |
| 3 | Exactly 1 Major |
| 2 | 2 Majors |
| 1 | 3 or more Majors |
| 0 | Any Critical |
| N/A | The diff doesn't touch anything the dimension covers |

### What each dimension looks at

The rule IDs come from the service's **Dimensions** table. Beyond the rules, each dimension covers:

**Test coverage**
- New or changed logic without tests, tests that can't fail (no assertions, asserting on mocks only), tests that hit a real backend.
- 5: every changed domain function and core module is tested, including edge cases. 3: one changed module with logic has no tests. 0: tests were deleted or skipped to make the pipeline pass.

**Architecture**
- Each piece of code in its layer, dependencies pointing the right way, no feature reaching into another.
- 5: new code follows the layers in the conventions exactly. 3: one layer bypassed (e.g. a component calling the API class instead of the service). 0: not applicable; architecture problems are Major at most unless they cause a security issue.

**Code style**
- Lint, naming, types, readability, dead code, UI conventions.
- 5: reads like the existing code. 3: one MUST rule broken (e.g. `any`). 0: not applicable unless a Critical rule is listed here.

**API style**
- How the frontend talks to backends: DTO naming and placement, API class methods, query keys, invalidation, error handling.
- 5: new endpoints look like the conventions' examples. 3: one MUST rule broken (e.g. a URL built by hand instead of `params`). 0: not applicable unless a Critical rule is listed here.

**Security**
- Secrets, data exposed to the browser, XSS (`dangerouslySetInnerHTML`, unescaped HTML), tokens in `localStorage`, open redirects, unchecked Server Actions or route handlers, trusting client-side checks, vulnerable new dependencies.
- 5: nothing found. 3: one Major (e.g. a vulnerable dependency added). 0: a secret leaked or an exploitable hole.

**Migration safety**
- Changes that break deploys, other services or existing users: dependency upgrades (especially majors), lockfile changes without `package.json` changes, new, renamed or removed environment variables, framework config changes, renamed or removed routes, DTOs no longer matching the backend, renamed query keys whose invalidations weren't updated.
- 5: no risky change, or each one is called out in the MR description with what the deployment needs. 3: one risky change not mentioned (e.g. a new required environment variable). 0: a change that breaks production on deploy with no way back.

## 3. Overall score (0–100)

Weighted average of the dimension scores, leaving out N/A dimensions and rescaling the remaining weights:

| Dimension | Weight |
|---|---|
| Security | 25 |
| Architecture | 20 |
| Test coverage | 15 |
| API style | 15 |
| Migration safety | 15 |
| Code style | 10 |

`overall = round(100 × Σ(weight × score / 5) / Σ(weight of scored dimensions))`

The overall score is for comparing MRs and spotting trends. It never decides the verdict.

## 4. Verdict

Apply the first row that matches:

| Verdict | When |
|---|---|
| ⛔ **Block** | Any 🔴 Critical finding |
| 🔁 **Request changes** | Any 🟠 Major finding, any dimension at 2 or below, or any check failing |
| ✅ **Approve with comments** | Only 🟡 Minor and ⚪ Nit findings |
| ✅ **Approve** | No findings, or ⚪ Nits only |

If a check couldn't run, the verdict can't be better than ✅ Approve with comments, and the report says which check is missing.

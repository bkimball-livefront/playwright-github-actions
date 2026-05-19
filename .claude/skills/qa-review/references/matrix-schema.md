# Traceability matrix — schema

Rendered as markdown, but conceptually:

```json
{
  "summary": {
    "critical": 0, "gaps": 0, "manual": 0,
    "verdict": "Ready to ship." | "Needs attention before merge." | "Not ready — critical gaps found."
  },
  "files": [{
    "file": "src/auth/jwt.ts",
    "change": "modified|added|deleted",
    "gap": "critical|yes|no",
    "risk": "high|medium|low|null",
    "shallow": true,
    "testedBy": ["tests/auth/jwt.test.ts"],
    "unitScenarios": [{ "text": "...", "confidence": "high|review", "needs": null }],
    "e2eScenarios": [...],
    "securityScenarios": [{ "text": "...", "confidence": "high|review", "needs": null }],
    "edgeCaseScenarios": [{ "text": "...", "confidence": "high|review", "needs": null }],
    "manualCases": [{ "text": "..." }]
  }]
}
```

## Rules

- `critical` = zero coverage on auth/sessions/payments/permissions/core data. Only level that blocks "ready to ship".
- `yes` = meaningful gap, non-critical domain.
- `no` = adequate coverage.
- `risk` is orthogonal to gap — a fully-covered payment module can still be high risk if only happy paths are tested.
- `high` confidence = writable from source alone. Anything else → `review` with specific `needs`.
- `shallow` = file has tests but they're misleading: check for fewer than 3 assertions, happy-path-only, no mocks for external deps, or no error-state tests. Set `true` only when 2+ signals are present.
- `testedBy` = list of test file paths that import or reference this source file. Used to populate the Regression Risk section.

## Scenario counts

- gap=critical/yes: 3–5 unit, 2–3 E2E (UI/API only), 2–3 security (critical-domain files only), 2–3 edge cases, 2–3 manual.
- gap=no: matrix row only (plus shallow flag if applicable).
- Security scenarios are for adversarial/trust-boundary cases — token replay, IDOR, privilege escalation, payment idempotency, etc. They differ from edge cases (unexpected user flows) in that they assume a motivated bad actor.
- Edge cases focus on unexpected user flows (out-of-order actions, double submissions, interrupted flows, back-navigation, expired sessions mid-flow). Generated for critical/high risk files in both PR mode and repo audit.
- Never pad. Two sharp > six generic.

## Verdict

- Any critical → "Not ready — critical gaps found."
- No critical, any yes → "Needs attention before merge."
- All no → "Ready to ship."

## Write priority queue ranking

Order: critical > yes for gap; high > review for confidence; security > edge > unit > E2E for category. Surface the top 3–5 as the "Write This First" table after the full matrix.

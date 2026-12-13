---
description: Interpret an OWASP ZAP gate that passes with a reviewed High suppression without mistaking the result for a clean scan or a security certification.
---

# Interpreting Passing ZAP Gates with Reviewed Suppressions

A passing dynamic application security testing (DAST) gate does not necessarily mean that the scanner reported no
alerts. It means that the evaluated result satisfied the gate's threshold and prerequisites for the tested target and
configuration.

This worked example uses the successful
[NetCoreApplicationTemplate CI run from December 12, 2026](https://github.com/AsiBackbone/NetCoreApplicationTemplate/actions/runs/49010928848).
That run predates the repository's current instance-based summary, so its retained report is normalized here into the
current four-row view. The example teaches how to read the result; it does not establish a confirmed vulnerability or
certify the generated application as secure.

> **Central lesson:** Read the verdict, prerequisites, instance counts, and reviewed dispositions together. A
> suppressed High instance remains a High scanner finding and remains visible, but it does not fail the gate while its
> narrow reviewed conditions still hold.

## The worked result

The gate used a **Medium** threshold. It therefore failed on any unsuppressed Medium or High instance. Low and
Informational instances remained report-only.

| Risk | Detected | Suppressed | Unsuppressed |
| --- | ---: | ---: | ---: |
| High | 1 | 1 | 0 |
| Medium | 0 | 0 | 0 |
| Low | 0 | 0 | 0 |
| Informational | 4 | 0 | 4 |

The original summary showed two Informational **alert types**. The instance view explains how those two types produced
four findings:

- rule 10024, **Information Disclosure - Sensitive Information in URL**, contributed one instance: the intentional
  passive-scan canary;
- rule 10104, **User Agent Fuzzer**, contributed three instances; and
- all four remain visible as unsuppressed Informational instances below the Medium threshold.

The High row came from one rule 6 **Path Traversal** instance. It was covered by one reviewed suppression, so the row
is `1 detected / 1 suppressed / 0 unsuppressed`. Suppression changes the gate treatment, not the scanner-assigned
severity and not the detected count.

The result passes only when all three questions have favorable answers:

1. Did the scope guard confirm that the scanner stayed on the authorized loopback origin?
2. Did rule 10024 fire on the designated canary URL, proving that passive analysis processed the fixture?
3. Are there zero unsuppressed instances at or above the Medium threshold?

A severity table alone cannot answer the first two questions.

## Why the High login finding was suppressed

The reviewed rule 6 finding concerned the login endpoint's `ReturnUrl` parameter. The application treats that value as
a redirect target, validates that it is local, and does not use it as a file-system path. ZAP reported the result with
Low confidence and an empty evidence field. Reviewers classified it as a scanner limitation rather than an application
defect.

That conclusion is recorded, not implied by the passing badge. The
[disposition file at the run commit](https://github.com/AsiBackbone/NetCoreApplicationTemplate/blob/3f88fbe806c898a1a5dae9e0b2697576881d4ae6/.zap/alert-suppressions.json)
contains the historical rationale, scope, owner, and review condition.

The December 12 gate matched only the rule ID and anchored URL pattern. Its rationale mentioned Low confidence and no
reported evidence, but the file did not yet have `parameter`, `confidence`, `evidenceCondition`, or `reviewBy` fields,
and the gate did not enforce those observations as match conditions or expire the entry automatically.

[PR #801](https://github.com/AsiBackbone/NetCoreApplicationTemplate/pull/801) later strengthened the
[current disposition schema](https://github.com/AsiBackbone/NetCoreApplicationTemplate/blob/0d7b98efab7d923fb1774094cd31b00d9502f55e/.zap/alert-suppressions.json).
Keep the historical result and the current guardrails distinct:

| Review question | December 12 run | Current post-#801 entry |
| --- | --- | --- |
| Which scanner rule is covered? | `pluginId` | `pluginId` |
| What request surface is covered? | Anchored `urlPattern` | Anchored `urlPattern` plus exact `parameter` |
| Why is the behavior not treated as a defect? | `rationale` | `rationale` |
| Who owns reassessment? | `owner` | `owner` |
| What application change requires another review? | `reviewCondition` | `reviewCondition` |
| When does the review expire? | Not enforced by that schema | `reviewBy` |
| Which scanner observations must remain true? | Described in prose, not gate conditions | `confidence` and `evidenceCondition` |

The scope is deliberately narrow. A disposition is not permission to ignore all rule 6 alerts, all login alerts, or
all uses of `ReturnUrl`.

### New evidence changes the decision

For the historical run, `reviewCondition` named changes to the application's `ReturnUrl` handling; it did not encode
confidence or evidence changes as review triggers, and the gate did not automatically invalidate the suppression when
those scanner observations changed. A reviewer should still treat changed scanner output as new evidence requiring
fresh triage, but that is current review practice rather than a condition the December 12 entry enforced. In the
current schema, the suppression additionally depends on the scanner continuing to report Low confidence and a present,
empty evidence field for the exact parameter. The current gate fails closed when those facts cannot be verified.

Reassess instead of silently suppressing when, for example:

- the evidence field becomes non-empty or is missing;
- confidence changes or is no longer recognized;
- the rule, parameter, or URL falls outside the reviewed scope;
- login handling changes so the redirect value reaches file-backed input; or
- the review date expires.

The report and disposition may contain security-relevant detail. Keep credentials, cookies, query values, attack
payloads, and response evidence out of public summaries. Use the repository's security-reporting process when a result
may describe an exploitable defect.

## What would make the same table fail?

Suppose the scanner reports a second High instance that the reviewed disposition does not cover:

| Risk | Detected | Suppressed | Unsuppressed |
| --- | ---: | ---: | ---: |
| High | 2 | 1 | 1 |
| Medium | 0 | 0 | 0 |
| Low | 0 | 0 | 0 |
| Informational | 4 | 0 | 4 |

The verdict changes to **failed** because one High instance is unsuppressed at the Medium threshold. The original
review does not expand merely because the new finding shares a severity or scanner rule.

The same fail-closed reasoning applies outside the severity table:

- **Scope failure:** any report site, alert instance, or requested URL outside the authorized origin fails the result,
  even when no Medium or High alert is present.
- **Missing canary:** if rule 10024 does not fire on the designated canary URL, the scanner may not have analyzed the
  expected traffic. An all-zero severity table is not accepted as clean evidence.
- **Other rule 10024 instances:** only rule 10024 on the exact canary URL proves scanner activity. The same rule on a
  different URL is an ordinary finding and is counted and triaged normally.

## What the passing result does and does not show

The run supports a bounded statement: ZAP 2.17 analyzed the package-generated application on its disposable loopback
CI host, the scope and canary prerequisites passed, and the report contained no unsuppressed Medium or High instance
under the reviewed gate configuration.

It does **not** show that:

- the application or a consumer deployment is secure;
- excluded or undiscovered routes were tested;
- every identity, role, claim set, parameter, or business abuse case was exercised;
- stronger, longer-running, out-of-band, or unconfigured scanner rules were run;
- TLS, ingress, production identity providers, infrastructure, or external dependencies were assessed; or
- DAST replaces threat modeling, authorization tests, source review, dependency and container scanning, manual abuse
  testing, or penetration testing.

Configuration matters. A different host, middleware order, authentication setup, route set, scanner plan, or
deployment boundary needs its own evidence and review.

## Repository-specific guides

Use the owning repository guide for exact workflow behavior, local reproduction, triage, and disposition schema:

- [AsiBackbone DAST Smoke Coverage](https://asibackbone.github.io/AsiBackbone/quality/dast-smoke-coverage.html)
  covers its plain sample and package-generated template target.
- [NetCoreApplicationTemplate Dynamic Application Security Testing](https://asibackbone.github.io/NetCoreApplicationTemplate/articles/dynamic-application-security-testing.html)
  owns the dated example used on this page.
- [ReferenceApplication Dynamic Application Security Testing](https://asibackbone.github.io/ReferenceApplication/dynamic-application-security-testing.html)
  separates authenticated Development and unauthenticated Production-shaped results.

The repositories share the interpretation pattern—instance counts, threshold, scope guard, scanner canary, and narrow
reviewed dispositions—but their targets, exclusions, environments, and assurance limits are not interchangeable.


# Problem-Oriented Standalone Article Backlog

This backlog prioritizes candidate standalone technical articles for `AsiBackbone/Learning` around problems and search language that .NET developers, architects, security practitioners, and AI-integration teams already use.

It is an editorial planning surface, not a publication quota and not a second curriculum roadmap. `ROADMAP.md` remains the strategic source of truth for Learning. [Requested Topics](requested-topics.md) remains the community intake surface for curriculum ideas. This backlog answers a narrower question:

> **Which existing Learning ideas are strong candidates for a standalone, problem-oriented article that can be useful before a reader knows AsiBackbone terminology?**

The current Articles archive demonstrates the intended shape with [Your Authorization Check Runs Too Late](../docs/articles/2026/authorization-check-runs-too-late.md) and [A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy](../docs/articles/2026/ci-badge-does-not-prove-package-integrity.md).

## Selection Principles

Prioritize a candidate when it has all or most of these properties:

- The title can be expressed in terminology ordinary .NET or architecture practitioners recognize.
- The reader arrives with a concrete technical question, failure mode, or design choice.
- Existing Learning material is deep enough to support the article without inventing a new curriculum topic first.
- The article can stand alone without prerequisites or prior knowledge of Learning vocabulary.
- The article adds a problem-first synthesis, walkthrough, checklist, or comparison rather than copying a curriculum page into a second location.
- The argument naturally leads to a small number of deeper tutorials, samples, labs, security pages, or comparisons.
- The article remains useful even when the reader never installs `AsiBackbone` or another organization package.
- The likely subject is evergreen enough to justify a permanent `/articles/<year>/<slug>.html` URL.

Do not create an article merely because a curriculum page already exists or because a publishing cadence needs another item. Search usefulness and technical quality outrank page count and frequency.

The titles below are editorial hypotheses based on recognizable reader problems and the material already present in Learning. They are **not claims about measured search volume**. A dedicated implementation issue may refine the title and slug before publication.

## Priority Model

| Priority | Meaning |
| --- | --- |
| **P0 — next publication set** | Strong standalone search problem, substantial source material, and a clear article/curriculum distinction. These are the candidates to consider first. |
| **P1 — strong follow-on** | Strong candidate with good source depth, but lower priority than the first publication set or some overlap that should be managed deliberately. |

A backlog item becomes implementation work only when a dedicated issue is opened for that article. The implementation issue should record the final problem statement, working title, proposed permanent slug, supporting Learning sources, and scope boundaries. Record the issue number beside the candidate when that promotion happens.

---

## Published P0 Candidates

### 1. When ASP.NET Core Authorization Is Not Enough

- **Priority:** P0
- **Implementation issue:** [#218](https://github.com/AsiBackbone/Learning/issues/218)
- **Publication:** [Published August 26, 2026](../docs/articles/2026/when-aspnet-core-authorization-is-not-enough.md)
- **Permanent slug:** `when-aspnet-core-authorization-is-not-enough`

#### Reader / search problem

A .NET developer already uses roles, policies, handlers, or resource-based authorization and wants to know when those mechanisms stop expressing the complete lifecycle decision. Typical questions include:

- Is authorization enough if an operation may need deferral, acknowledgment, escalation, or a later execution boundary?
- When should workflow state or operational policy remain separate from `IAuthorizationService`?
- How can authorization succeed while the operation still should not execute yet?

#### Existing Learning support

- [When ASP.NET Core Authorization Is Enough](../docs/architecture/when-aspnet-core-authorization-is-enough.md)
- [Your Authorization Check Runs Too Late](../docs/articles/2026/authorization-check-runs-too-late.md)
- [Decision Before Execution](../docs/tutorials/decision-before-execution.md)
- [Policy Context and Explicit Decision Outcomes](../docs/tutorials/policy-context-and-explicit-decision-outcomes.md)

#### Article / curriculum distinction

The existing authorization comparison is the deeper architecture treatment of what ASP.NET Core already provides and where a broader lifecycle can become useful. The standalone article should start from recognizable symptoms—late operational checks, richer lifecycle outcomes, delayed execution, or independently changing policy—and give a compact decision guide. It should not reproduce the full framework comparison.

#### Natural deeper path

Lead readers first to the ASP.NET Core authorization comparison, then to Decision Before Execution when they genuinely need an explicit operation-level boundary.

---

### 2. How to Test That a Denied Operation Never Executes

- **Priority:** P0
- **Implementation issue:** [#217](https://github.com/AsiBackbone/Learning/issues/217)
- **Publication:** [Published August 26, 2026](../docs/articles/2026/test-denied-operation-never-executes.md)
- **Permanent slug:** `test-denied-operation-never-executes`

#### Reader / search problem

A developer can test that a method returns `Denied`, `Forbid`, or another blocked result, but wants evidence that no protected side effect occurred. The practical question is:

> How do I test the absence of execution rather than only the decision result?

#### Existing Learning support

- [Decision Before Execution](../docs/tutorials/decision-before-execution.md)
- [Decision Before Execution runnable sample](../samples/decision-before-execution/README.md)
- [Decision Before Execution lab](../docs/labs/decision-before-execution.md)
- [Your Authorization Check Runs Too Late](../docs/articles/2026/authorization-check-runs-too-late.md)

#### Article / curriculum distinction

The foundational tutorial teaches the whole proposal-to-decision-to-execution pattern. This article should be narrower and test-driven: isolate the executor, instrument or substitute it, assert invocation count or another deterministic side-effect boundary, and explain why a returned denial is weaker evidence than a denial plus zero executor calls.

#### Natural deeper path

Send readers to the runnable sample for executable evidence and then to the lab if they want to practice moving a late or coupled check in front of the executor.

---

### 3. Do You Need a Capability Token, or Are Roles and Claims Enough?

- **Priority:** P0
- **Implementation issue:** [#220](https://github.com/AsiBackbone/Learning/issues/220)
- **Publication:** [Published September 2, 2026](../docs/articles/2026/roles-claims-or-capability-token-dotnet.md)
- **Permanent slug:** `roles-claims-or-capability-token-dotnet`

#### Reader / search problem

A .NET architect understands roles and claims but is considering a short-lived capability or continuation token and wants to know whether that extra authority model is justified. Common questions include:

- When are normal role or claims policies sufficient?
- When does delayed, delegated, or cross-process execution need narrower authority?
- Is a capability token just another JWT with different claims, or does it represent a different lifecycle responsibility?

#### Existing Learning support

- [Role-Based, Claims-Based, and Capability-Based Authorization](../docs/architecture/role-based-claims-based-and-capability-based-authorization.md)
- [Scoped Capability and Host-Owned Execution](../docs/tutorials/scoped-capability-and-host-owned-execution.md)
- [Replay Protection and Bounded Use](../docs/security/replay-protection-and-bounded-use.md)
- [Agent and Tool Authorization Models and Host-Owned Execution](../docs/architecture/agent-and-tool-authorization-models-and-host-owned-execution.md)

#### Article / curriculum distinction

The architecture comparison provides the full semantic treatment of role, claim, and capability authority. The standalone article should be a practical selection guide built around recognizable .NET scenarios: immediate same-host execution, queued work, delegated workers, cross-service calls, and bounded one-time operations. It should emphasize when **not** to introduce capability infrastructure.

#### Natural deeper path

Use the role/claims/capability comparison for the full model, then Scoped Capability and Host-Owned Execution for lifecycle design and replay protection when a bounded token is actually justified.

---

### 4. Why an AI Tool Call Is a Proposal, Not Authority

- **Priority:** P0
- **Implementation issue:** [#219](https://github.com/AsiBackbone/Learning/issues/219)
- **Publication:** [Published August 28, 2026](../docs/articles/2026/why-ai-tool-call-is-only-a-proposal.md)
- **Permanent slug:** `why-ai-tool-call-is-only-a-proposal`

#### Reader / search problem

A developer is wiring model function/tool calling into application code and needs to know whether a syntactically valid model-generated call can be treated as permission to invoke the underlying tool.

The recognizable failure path is:

```text
model output
    ↓
valid tool call
    ↓
real side effect
```

#### Existing Learning support

- [Governed AI Tool Gateway](../docs/tutorials/governed-ai-tool-gateway.md)
- [Typed AI Proposed Intent and Schema-Validation Boundaries](../docs/ai-integration/typed-ai-proposed-intent-and-schema-validation-boundaries.md)
- [Agent and Tool Authorization Models and Host-Owned Execution](../docs/architecture/agent-and-tool-authorization-models-and-host-owned-execution.md)
- [Governed AI Tool Gateway runnable sample](../samples/governed-ai-tool-gateway/README.md)
- [Governed AI Tool Gateway lab](../docs/labs/governed-ai-tool-gateway.md)

#### Article / curriculum distinction

The gateway tutorial composes the full proposal, context, decision, acknowledgment, capability, execution, and evidence lifecycle. The standalone article should make one narrower argument: model output is untrusted proposed intent, and successful parsing or schema validation does not grant authority. A minimal host-owned tool loop can make that distinction concrete without requiring the full curriculum.

#### Natural deeper path

Point implementation-focused readers to typed proposal/schema validation and then to the runnable gateway sample when they need the complete host-owned boundary.

---

## Published P1 Candidates

### 5. Authorization vs. Approval vs. Acknowledgment: Which Decision Do You Actually Have?

- **Priority:** P1
- **Implementation issue:** [#375](https://github.com/AsiBackbone/Learning/issues/375)
- **Publication:** [Published September 27, 2026](../docs/articles/2026/authorization-vs-approval-vs-acknowledgment.md)
- **Permanent slug:** `authorization-vs-approval-vs-acknowledgment`

#### Reader / search problem

Teams often use `authorized`, `approved`, `confirmed`, and `acknowledged` as if they meant the same thing. That creates ambiguity around who may request an operation, who may review it, what a user merely accepts, and what authority the executor still needs.

#### Existing Learning support

- [Human-in-the-Loop Governance Workflows](../docs/governance/human-in-the-loop-governance-workflows.md)
- [Decision Receipts and Acknowledgment](../docs/tutorials/decision-receipts-and-acknowledgment.md)
- [Workflow Engines, Human Approval Systems, and Governed Execution](../docs/architecture/workflow-engines-human-approval-and-governed-execution.md)
- [When ASP.NET Core Authorization Is Enough](../docs/architecture/when-aspnet-core-authorization-is-enough.md)

#### Article / curriculum distinction

The deeper pages model complete review and workflow lifecycles. This article should be a terminology-and-failure-mode guide for ordinary application teams: define each decision in plain language, show what evidence each one creates, and demonstrate why `Acknowledged = true` or workflow state `Approved` should not silently become execution permission.

#### Natural deeper path

Lead to Human-in-the-Loop Governance Workflows for long-running review and to Decision Receipts and Acknowledgment for the pause/resume evidence model.

---

### 6. Your Audit Log Records the Story, Not the Decision

- **Priority:** P1
- **Implementation issue:** Not opened; published via [#286](https://github.com/AsiBackbone/Learning/pull/286)
- **Publication:** [Published September 7, 2026](../docs/articles/2026/your-audit-log-is-not-evidence.md)
- **Permanent slug:** `your-audit-log-is-not-evidence`

#### Reader / search problem

A team already records application or security logs and wants to know whether those logs are enough to explain why a consequential operation was allowed, denied, deferred, acknowledged, or executed.

#### Existing Learning support

- [Decision Receipts and Acknowledgment](../docs/tutorials/decision-receipts-and-acknowledgment.md)
- [Event Sourcing, Audit Trails, and Governance Decision Provenance](../docs/architecture/event-sourcing-audit-trails-and-governance-decision-provenance.md)
- [Secure Logging Across Trust Boundaries](../docs/security/secure-logging-across-trust-boundaries.md)
- [Policy Versioning and Decision Provenance](../docs/governance/policy-versioning-and-decision-provenance.md)

#### Article / curriculum distinction

The architecture comparison distinguishes operational logs, audit trails, decision receipts, and event sourcing in depth. The standalone article should start with a familiar log entry and ask what it cannot reconstruct: exact intent, authoritative context, policy identity, reason codes, acknowledgment lineage, and whether execution followed. It should avoid implying that every application needs a specialized governance store.

#### Natural deeper path

Use the event-sourcing/audit/provenance comparison for record-model selection and Secure Logging Across Trust Boundaries when the immediate concern is safe operational telemetry.

---

### 7. Policy as Code in ASP.NET Core Without Overengineering

- **Priority:** P1
- **Implementation issue:** [#377](https://github.com/AsiBackbone/Learning/issues/377)
- **Publication:** [Published September 30, 2026](../docs/articles/2026/policy-as-code-aspnet-core-without-overengineering.md)
- **Permanent slug:** `policy-as-code-aspnet-core-without-overengineering`

#### Reader / search problem

A team wants policy-as-code or more maintainable decision logic but does not know whether it needs custom application code, ASP.NET Core authorization policies, a rules engine, an embedded policy engine, or a remote policy service.

#### Existing Learning support

- [Policy Engines, Rules Engines, and Distributed Policy Enforcement](../docs/architecture/policy-engines-rules-engines-and-distributed-policy-enforcement.md)
- [When ASP.NET Core Authorization Is Enough](../docs/architecture/when-aspnet-core-authorization-is-enough.md)
- [When a Simple Application Service Is Enough](../docs/architecture/when-a-simple-application-service-is-enough.md)
- [Policy Context and Explicit Decision Outcomes](../docs/tutorials/policy-context-and-explicit-decision-outcomes.md)

#### Article / curriculum distinction

The policy-engine comparison is advanced and covers PDP/PEP placement, distribution, caching, freshness, failure modes, and multiple engine categories. The standalone article should be a proportionality guide for an ASP.NET Core application: start with ordinary code or framework policies, identify the pressure that justifies externalized policy, and explain why a remote engine is not a maturity requirement.

#### Natural deeper path

Send readers to the full policy-engine comparison only after the simpler application-service and ASP.NET Core authorization options have been considered.

---

### 8. When Should a Workflow Engine Own the Decision?

- **Priority:** P1
- **Implementation issue:** [#394](https://github.com/AsiBackbone/Learning/issues/394)
- **Publication:** [Published October 5, 2026](../docs/articles/2026/when-workflow-engine-should-own-decision.md)
- **Permanent slug:** `when-workflow-engine-should-own-decision`

#### Reader / search problem

A team already has a workflow engine with states, retries, timers, and approvals and wants to know whether policy decisions should live inside that workflow or remain separately evaluated at a protected boundary.

#### Existing Learning support

- [Workflow Engines, Human Approval Systems, and Governed Execution](../docs/architecture/workflow-engines-human-approval-and-governed-execution.md)
- [Human-in-the-Loop Governance Workflows](../docs/governance/human-in-the-loop-governance-workflows.md)
- [Decision Before Execution](../docs/tutorials/decision-before-execution.md)
- [Policy Engines, Rules Engines, and Distributed Policy Enforcement](../docs/architecture/policy-engines-rules-engines-and-distributed-policy-enforcement.md)

#### Article / curriculum distinction

The existing workflow comparison gives the complete responsibility model. This article should be organized around concrete choices: same-trust-boundary orchestration, approval state, independently changing policy, delayed retries, and execution authority. The key question is not whether a workflow product is capable of running rules, but whether workflow position is being mistaken for current permission.

#### Natural deeper path

Lead to the workflow-engine comparison for detailed scenarios and to Human-in-the-Loop Governance Workflows when durable review state is the main problem.

---

### 9. How Short-Lived Execution Authority Differs from User Authorization

- **Priority:** P1
- **Implementation issue:** [#395](https://github.com/AsiBackbone/Learning/issues/395)
- **Publication:** [Published October 3, 2026](../docs/articles/2026/short-lived-execution-authority-vs-user-authorization.md)
- **Permanent slug:** `short-lived-execution-authority-vs-user-authorization`

#### Reader / search problem

A developer is considering a short-lived token for a worker, background job, gateway, or delayed action and needs to understand why the user's original authorization is not automatically the right credential or authority to carry forward.

#### Existing Learning support

- [Scoped Capability and Host-Owned Execution](../docs/tutorials/scoped-capability-and-host-owned-execution.md)
- [Role-Based, Claims-Based, and Capability-Based Authorization](../docs/architecture/role-based-claims-based-and-capability-based-authorization.md)
- [Replay Protection and Bounded Use](../docs/security/replay-protection-and-bounded-use.md)
- [Replay Protection and Bounded Use runnable sample](../samples/replay-protection-and-bounded-use/README.md)

#### Article / curriculum distinction

This is narrower than the roles/claims/capabilities selection article. It should focus on the **time and execution-boundary handoff**: an actor may be authorized now, but a later executor should receive only the resource, operation, audience, lifetime, and use count it needs. The article should also state clearly when the same trusted host can simply execute immediately without minting another token.

#### Natural deeper path

Lead to Scoped Capability and Host-Owned Execution for the complete lifecycle and replay protection for one-time, stale, or reused authority.

---

### 10. What Should an AI Tool Gateway Validate Before Execution?

- **Priority:** P1
- **Implementation issue:** [#371](https://github.com/AsiBackbone/Learning/issues/371)
- **Publication:** [Published September 27, 2026](../docs/articles/2026/validate-ai-tool-call-before-execution.md)
- **Permanent slug:** `validate-ai-tool-call-before-execution`

#### Reader / search problem

A developer already accepts AI tool/function calls and wants a concrete host-side validation checklist before invoking a consequential handler. Typical questions are:

- Is valid JSON enough?
- Where should tool allowlisting and schema validation occur?
- Which values can come from the model and which must come from authenticated or authoritative host context?
- What should happen to unknown tools or semantically invalid arguments?

#### Existing Learning support

- [Typed AI Proposed Intent and Schema-Validation Boundaries](../docs/ai-integration/typed-ai-proposed-intent-and-schema-validation-boundaries.md)
- [Governed AI Tool Gateway](../docs/tutorials/governed-ai-tool-gateway.md)
- [Trust Boundaries and Least Privilege](../docs/security/trust-boundaries-and-least-privilege.md)
- [Governed AI Tool Gateway runnable sample](../samples/governed-ai-tool-gateway/README.md)

#### Article / curriculum distinction

Candidate 4 establishes the authority model: a tool call is a proposal. This candidate should be implementation-oriented and begin one step later, with the host receiving structured output. It should walk through structural parsing, allowlisting, schema validation, semantic validation, authoritative-context resolution, authorization/policy evaluation, and the final execution check without duplicating the full gateway tutorial.

#### Natural deeper path

Lead to Typed AI Proposed Intent for the four-stage acceptance model and to the runnable gateway sample for end-to-end behavior.

---

### 11. Can One Worker Safely Execute Delayed Operations for Many Tenants?

- **Priority:** P1
- **Implementation issue:** [#398](https://github.com/AsiBackbone/Learning/issues/398)
- **Publication:** [Published October 6, 2026](../docs/articles/2026/multi-tenant-worker-execution-authority.md)
- **Permanent slug:** `multi-tenant-worker-execution-authority`

#### Reader / search problem

A team runs one shared background worker, gateway, or executor that performs delayed operations for many tenants, and wants to know what actually keeps one tenant's authority from reaching another tenant's resources. Typical questions include:

- Is checking that the grant's tenant matches the resource's tenant enough?
- How should a workload identity be represented so that it is unambiguous across issuers and tenant directories?
- When does tenant isolation require separate worker identities, credentials, or execution partitions rather than one shared worker?
- Can token exchange produce a tenant-bound execution credential, and who must decide which tenant it is bound to?
- How do claim mapping and identity normalization in ASP.NET Core affect execution-time identity checks?

#### Existing Learning support

- [How Short-Lived Execution Authority Differs from User Authorization](../docs/articles/2026/short-lived-execution-authority-vs-user-authorization.md)
- [Capability-Scoped Background Operation](../docs/case-studies/capability-scoped-background-operation.md)
- [Multi-Tenant and Regional Policy Overlay](../docs/case-studies/multi-tenant-and-regional-policy-overlay.md)
- [Trust Boundaries and Least Privilege](../docs/security/trust-boundaries-and-least-privilege.md)
- [Scoped Capability and Host-Owned Execution](../docs/tutorials/scoped-capability-and-host-owned-execution.md)

#### Article / curriculum distinction

The execution-authority article deliberately keeps its tenant caveat short. This candidate should take up the distinctions that review of that article surfaced:

- Tenant equality between grant and resource prevents cross-tenant substitution, but does not isolate tenants from a compromised shared worker that is legitimately authorized for all of them. Compromise isolation requires separately enforced identities, credentials, permissions, or execution partitions, never a tenant value supplied by the worker.
- Workload identity should be a validated, structured identity, such as issuer and subject, or issuer, tenant, and principal object ID, compared as fields or one canonical encoding. Application or client IDs and tenant-local service principals answer different questions, and the article should describe them accurately for the identity providers it names.
- Regional or partition-specific worker identities create a boundary only when they have genuinely separate credentials and permissions. A different name on shared credentials does not, and regional identity alone does not establish data-sovereignty compliance.
- Tenant-scoped token exchange is an optional additional control. The issuer, not the worker, must authorize the tenant binding, and the protected host still enforces the tenant boundary.
- Execution-time identity comparison depends on deliberate claim mapping: derive one canonical identity after token validation, and reject missing or conflicting required claims rather than falling back silently.

The article should remain representation- and vendor-neutral in its recommendations, using a specific identity provider only to illustrate identifier semantics, and should state when a single shared worker with ordinary tenant checks is sufficient.

#### Natural deeper path

Lead to Capability-Scoped Background Operation for the queue and worker lifecycle, Multi-Tenant and Regional Policy Overlay for tenant and regional policy composition, and Trust Boundaries and Least Privilege for credential and identity separation.

---

### 12. Should Authorization Fail Open, Fail Closed, or Defer?

- **Priority:** P1
- **Implementation issue:** [#403](https://github.com/AsiBackbone/Learning/issues/403)
- **Publication:** [Published October 10, 2026](../docs/articles/2026/fail-open-fail-closed-or-defer.md)
- **Permanent slug:** `fail-open-fail-closed-or-defer`

#### Reader / search problem

A protected operation depends on a remote policy decision point, risk service, attribute source, or other authorization dependency. When that dependency times out or returns incomplete evidence, the team must decide whether to fail open, fail closed, defer the operation, or use a bounded degraded mode. Typical questions include:

- Does "deny by default" mean every dependency outage must look like a permanent authorization denial?
- How should the system distinguish an explicit denial from a deferred, unavailable, or undeterminable decision?
- Can a last-known-good policy or cached attribute set be used safely, and how fresh may it be?
- Do retries, circuit breakers, or fallback handlers change who is authorized to perform the side effect?
- What should happen when the system cannot tell whether an external side effect already occurred?

#### Existing Learning support

- [Safe Degraded Mode and Fail-Safe Governance](../docs/labs/safe-degraded-mode-and-fail-safe-governance.md)
- [Policy Engines, Rules Engines, and Distributed Policy Enforcement](../docs/architecture/policy-engines-rules-engines-and-distributed-policy-enforcement.md)
- [Policy Context and Explicit Decision Outcomes](../docs/tutorials/policy-context-and-explicit-decision-outcomes.md)
- [Escalation Patterns in Governed Systems](../docs/governance/escalation-patterns-in-governed-systems.md)
- [Trust Boundaries and Least Privilege](../docs/security/trust-boundaries-and-least-privilege.md)

#### Article / curriculum distinction

The degraded-mode lab is a deep hands-on exercise, and the policy-engine architecture page treats partition behavior as one placement concern among many. This candidate is a concise, problem-first decision guide for teams facing the operational choice. It should reconcile OWASP's deny-by-default guidance with OPA's observation that the calling software owns fail-open versus fail-closed behavior, keep the invariant that no protected side effect executes without valid authority, keep explicit denial and unavailable evidence as different facts, separate transport resilience from authorization semantics, and require predetermined scope, freshness, version, and operation limits before any last-known-good policy is used. It should also state when a plain unavailable response is sufficient.

#### Natural deeper path

Lead to Safe Degraded Mode and Fail-Safe Governance for hands-on practice, Policy Engines, Rules Engines, and Distributed Policy Enforcement for placement, distribution, and staleness, and Escalation Patterns in Governed Systems for routing decisions to an independent authority.

---

### 13. Idempotency Does Not Prevent Authority Replay

- **Priority:** P1
- **Implementation issue:** [#417](https://github.com/AsiBackbone/Learning/issues/417)
- **Publication:** [Published October 12, 2026](../docs/articles/2026/idempotency-does-not-prevent-authority-replay.md)
- **Permanent slug:** `idempotency-does-not-prevent-authority-replay`

#### Reader / search problem

A team running queued work, background workers, or external API calls treats idempotency keys, duplicate-message handling, capability replay protection, and "exactly once" execution as interchangeable. A request can be idempotent while still accepting reused authority, and a one-use capability can still lead to a duplicated external effect after an ambiguous timeout. Typical questions include:

- If the downstream API accepts an idempotency key, is single-use authority redundant?
- If a capability can be used only once, is it safe to retry after a timeout?
- Does an inbox table or broker duplicate detection stop a resubmitted message from reusing authority?
- Which identifier should key replay state, operation deduplication, and the provider request?
- What should happen when the system cannot tell whether an external side effect already occurred?

#### Existing Learning support

- [Replay Protection and Bounded-Use Authority](../docs/security/replay-protection-and-bounded-use.md)
- [Cross-System Capability Exchange and Delegated Authority](../docs/advanced/cross-system-capability-exchange-and-delegated-authority.md)
- [Governed AI Tool Gateway](../docs/tutorials/governed-ai-tool-gateway.md)
- [Capability-Scoped Background Operation](../docs/case-studies/capability-scoped-background-operation.md)
- [When Should a Workflow Engine Own the Decision?](../docs/articles/2026/when-workflow-engine-should-own-decision.md)
- [Should Authorization Fail Open, Fail Closed, or Defer?](../docs/articles/2026/fail-open-fail-closed-or-defer.md)

#### Article / curriculum distinction

The replay-protection security page, lab ([#52](https://github.com/AsiBackbone/Learning/issues/52)), and executable sample ([#65](https://github.com/AsiBackbone/Learning/issues/65)) provide the deep distributed-state treatment, and the case study and cross-system page each distinguish replay from idempotency inside a larger design. This candidate is a concise, problem-first article a reader can find before learning the repository's terminology. It should start from one recognizable .NET scenario, define replay protection and idempotency separately in plain language, distinguish duplicate transport delivery, atomic capability consumption, operation identity, provider idempotency keys, and inbox/outbox deduplication, show both directions of the distinction with invariant tests, keep unknown execution outcomes separate from failures, and explain when ordinary idempotency is sufficient. It must not claim exactly-once effects or that an idempotency key is sufficient without authoritative storage and downstream semantics.

#### Natural deeper path

Lead to Replay Protection and Bounded-Use Authority for atomic consumption and failure windows, its lab and sample for hands-on practice, Capability-Scoped Background Operation for redelivery, execution identity, and ambiguous publication, and Cross-System Capability Exchange and Delegated Authority when authority crosses an independent boundary.

---

### 14. An Allowed Decision Does Not Mean the Operation Succeeded

- **Priority:** P1
- **Implementation issue:** [#418](https://github.com/AsiBackbone/Learning/issues/418)
- **Publication:** [Published October 13, 2026](../docs/articles/2026/allowed-decision-does-not-mean-execution-succeeded.md)
- **Permanent slug:** `allowed-decision-does-not-mean-execution-succeeded`

#### Reader / search problem

A team treats an `Allowed` decision, a completed approval, or a valid capability as evidence that the protected operation completed. When execution later fails or times out, the decision is rewritten, the operation is retried blindly, or the decision is read as proof of an effect that may not exist. Typical questions include:

- Why does the record say an operation was approved when it never happened?
- Should a decision be changed to `Denied` when the operation fails?
- How should a system record an operation whose outcome is unknown?
- When is a retry the same operation, and when does it need a new decision?
- Is undoing a completed operation part of the original operation, or a new one?

#### Existing Learning support

- [Deployment Approval and Infrastructure Change Gates](../docs/case-studies/deployment-approval-and-infrastructure-change-gates.md)
- [Sensitive-Data Access Decision](../docs/case-studies/sensitive-data-access-decision.md)
- [Replay Protection and Bounded-Use Authority](../docs/security/replay-protection-and-bounded-use.md)
- [Authorization vs. Approval vs. Acknowledgment](../docs/articles/2026/authorization-vs-approval-vs-acknowledgment.md)
- [Should Authorization Fail Open, Fail Closed, or Defer?](../docs/articles/2026/fail-open-fail-closed-or-defer.md)
- [Your Audit Log Records the Story, Not the Decision](../docs/articles/2026/your-audit-log-is-not-evidence.md)

#### Article / curriculum distinction

The deployment and sensitive-data case studies, the replay-protection page, and the related articles each explain the decision/execution distinction inside a larger design, and [#191](https://github.com/AsiBackbone/Learning/issues/191) and [#409](https://github.com/AsiBackbone/Learning/issues/409) cover deeper case-study and sample material. This candidate is a short, problem-first entry point for a reader whose approved or authorized operation failed. It should follow one operation through each lifecycle stage, keep the historical decision unchanged, separate decision, attempt, outcome, and reconciliation evidence, cover deterministic failure, ambiguous completion, retry, reconciliation, and compensation boundaries, and state when a synchronous result and ordinary logs are enough. It must not prescribe one storage engine, workflow product, or universal execution-state enum, imply that decision receipts prove external effects, or claim exactly-once execution.

#### Natural deeper path

Lead to the deployment case study for rollback and re-planning, the sensitive-data case study for evidence-failure ordering, Replay Protection and Bounded-Use Authority for consume-before-execute failure windows, and Idempotency Does Not Prevent Authority Replay for execution leases and reconciliation after an ambiguous timeout.

---

### 15. You Don't Need to Roll Back What You Never Merged

- **Priority:** P1
- **Implementation issue:** [#445](https://github.com/AsiBackbone/Learning/issues/445)
- **Publication:** [Published October 23, 2026](../docs/articles/2026/you-dont-need-to-roll-back-what-you-never-merged.md)
- **Permanent slug:** `you-dont-need-to-roll-back-what-you-never-merged`

#### Reader / search problem

A team maintains a long-lived .NET application derived from an upstream template, reference architecture, or framework baseline. The next .NET LTS generation changes the runtime, SDK, ASP.NET Core, EF Core, dependencies, and possibly the generated structure at once. The usual plan edits `main` and repairs it until CI is green, so an unfinished platform experiment becomes entangled with feature, maintenance, and security work, and the team ends up discussing rollback. Typical questions include:

- How can we evaluate a new .NET LTS without destabilizing the branch we support production from?
- When an upgraded build fails, how do we tell whether the template, the platform, or our own changes caused it?
- How do we keep shipping security fixes while a migration is in progress?
- What evidence should decide that a migration is ready to merge?
- Do we need a permanent baseline branch, or is a tag or a reproducible generator enough?

#### Existing Learning support

- [Retrofitting Governed Execution into an Existing ASP.NET Core Application](../docs/aspnetcore/retrofit-governed-execution-into-an-existing-application.md)
- [Architecture Decision Records Preserve Architectural Reasoning](../docs/aspnetcore/architecture-decision-records-preserve-architectural-reasoning.md)
- [A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy](../docs/articles/2026/ci-badge-does-not-prove-package-integrity.md)

#### Article / curriculum distinction

The retrofit playbook covers phased changes to application behavior, and the ADR page covers recording architectural reasoning. Neither addresses isolating a platform-generation experiment from the supported maintenance line. This article explains a preserved upstream baseline A, the application delta, a new baseline B generated with the same inputs, and an isolated integration candidate; distinguishes the three-way integration model from a literal Git merge; separates raw-baseline qualification from integrated-candidate qualification and "runs on the new LTS" from "ready to adopt it"; and covers maintenance on `main`, adoption evidence, discarding a failed candidate, post-adoption rollback, and the pattern's costs. It uses ReferenceApplication and NCAT as a bounded case study and must stay useful to readers who use neither. It must not present the pattern as a replacement for backups, deployment rollback, or recovery, claim that a baseline prevents breaking changes, or prescribe a universal branch name.

#### Natural deeper path

Lead to the retrofit playbook for phased change and stopping rules, the ADR page for recording why the baseline exists and when the strategy should change, and the ReferenceApplication refresh procedure for one concrete implementation.

---

## P0 — Next Publication Set

### 16. Your Retry Logic May Be Replaying an Authorization Decision

- **Priority:** P0
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published October 25, 2026](../docs/articles/2026/retry-logic-may-replay-authorization-decision.md)
- **Permanent slug:** `retry-logic-may-replay-authorization-decision`

#### Reader / search problem

A .NET team uses Polly, a queue, a worker, or another resilience mechanism to retry a failed operation and assumes that retrying execution also permits reuse of the decision or authority from the first attempt. Typical questions include:

- When a transient failure is retried, is the system retrying transport, one execution attempt, the logical operation, or the authority behind it?
- Can an earlier authorization decision be reused after policy, resource, actor, or risk context changes?
- Does an idempotency key make old authority safe to present again?
- When should a retry preserve the same operation identity, and when does it require reevaluation or new authority?

#### Existing Learning support

- [Replay Protection and Bounded-Use Authority](../docs/security/replay-protection-and-bounded-use.md)
- [Idempotency Does Not Prevent Authority Replay](../docs/articles/2026/idempotency-does-not-prevent-authority-replay.md)
- [An Allowed Decision Does Not Mean the Operation Succeeded](../docs/articles/2026/allowed-decision-does-not-mean-execution-succeeded.md)
- [Delayed Financial Payout and Ambiguous External Commit](../docs/case-studies/delayed-financial-payout-and-ambiguous-external-commit.md)

#### Article / curriculum distinction

The replay-protection material explains atomic consumption, and the existing articles separate idempotency, decisions, attempts, outcomes, and reconciliation in depth. This article should begin with automatic .NET retry behavior and make one narrower distinction: retry policy answers when an attempt may run again, not whether an old decision or grant remains valid. It should separate transport redelivery, execution retry, operation identity, authority reuse, reevaluation, and reconciliation; show at least one retryable pre-execution failure and one ambiguous post-send outcome; and explain when ordinary retry plus current authorization is sufficient. It must not imply that every retry needs a new token, that transient-fault libraries own authorization policy, or that idempotency proves authority freshness or exactly-once effects.

#### Natural deeper path

Lead to Idempotency Does Not Prevent Authority Replay for the identifier and ambiguous-outcome model, Replay Protection and Bounded-Use Authority for atomic consumption, and the delayed-payout case study for a complete reconciliation path.

---

### 17. Where Should Authorization Live in a .NET Application?

- **Priority:** P0
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published October 28, 2026](../docs/articles/2026/where-authorization-should-live-dotnet-application.md)
- **Permanent slug:** `where-authorization-should-live-dotnet-application`

#### Reader / search problem

A .NET developer knows an operation needs protection but is unsure whether the check belongs in middleware, an endpoint or controller, an authorization handler, an application service, a domain boundary, a policy engine, or the final execution gateway. The practical questions are:

- Which layer should authenticate the caller, resolve authoritative resource context, decide permission, and enforce the result?
- How close should enforcement be to the protected side effect?
- When is ASP.NET Core authorization sufficient, and when does delayed or delegated execution require another boundary?
- How can a team avoid both scattered checks and a centralized component that owns responsibilities it cannot safely know?

#### Existing Learning support

- [When ASP.NET Core Authorization Is Enough](../docs/architecture/when-aspnet-core-authorization-is-enough.md)
- [When a Simple Application Service Is Enough](../docs/architecture/when-a-simple-application-service-is-enough.md)
- [Policy Engines, Rules Engines, and Distributed Policy Enforcement](../docs/architecture/policy-engines-rules-engines-and-distributed-policy-enforcement.md)
- [Decision Before Execution](../docs/tutorials/decision-before-execution.md)

#### Article / curriculum distinction

The existing comparisons examine each mechanism separately. This article should synthesize them into a placement guide organized around responsibilities rather than framework features: authenticate at the host boundary, rebuild security-sensitive facts from authoritative sources, evaluate policy where the required facts and policy are available, and enforce immediately before the protected effect. It should compare common placements with concrete strengths and failure modes, include a proportional path from endpoint policy to application service to separate decision and execution boundaries, and make clear that one operation can legitimately involve more than one layer. It must not prescribe one universal layer, treat domain validation as a substitute for authorization, or imply that every application needs a remote policy engine or governed-execution pipeline.

#### Natural deeper path

Lead first to When ASP.NET Core Authorization Is Enough and When a Simple Application Service Is Enough, then to Decision Before Execution or the policy-engine comparison only when the operation's lifecycle or distribution justifies the additional boundary.

---

### 18. A Background Job Should Not Inherit Everything the User Could Do

- **Priority:** P0
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published November 2, 2026](../docs/articles/2026/background-job-should-not-inherit-user-authority.md)
- **Permanent slug:** `background-job-should-not-inherit-user-authority`

#### Reader / search problem

An authenticated user starts work in an ASP.NET Core request, but a queue or `BackgroundService` performs it later. The team needs to decide what identity and authority cross that asynchronous boundary. Typical questions include:

- Should the job carry the user's access token, claims, roles, or service credential?
- How can the worker receive permission for one report, export, or command without inheriting everything the user or worker service can do?
- Which actor should appear in audit evidence when a service executes work requested by a user?
- What changes when the user, resource, tenant, policy, or job state changes before execution?

#### Existing Learning support

- [How Short-Lived Execution Authority Differs from User Authorization](../docs/articles/2026/short-lived-execution-authority-vs-user-authorization.md)
- [Capability-Scoped Background Operation](../docs/case-studies/capability-scoped-background-operation.md)
- [Scoped Capability and Host-Owned Execution](../docs/tutorials/scoped-capability-and-host-owned-execution.md)
- [Shared Multi-Tenant Worker and Delayed Execution Isolation](../docs/case-studies/shared-multi-tenant-worker-and-delayed-execution-isolation.md)

#### Article / curriculum distinction

The existing article explains the conceptual distinction between user authorization and execution authority, while the case studies model complete delayed-execution designs. This article should use one ordinary `Generate Report` flow to teach least privilege across the HTTP-to-queue-to-worker boundary before introducing capability terminology. It should distinguish requester identity, worker identity, operation-specific authority, job delivery, and current host validation; compare simple same-host work with delayed or cross-process work; and explain when a stored job identifier plus current authorization is enough. It must not recommend copying bearer tokens into queue messages, erase the requesting actor from provenance, assume every background job needs a custom token, or present a worker's service identity as proof that each requested operation is allowed.

#### Natural deeper path

Lead to How Short-Lived Execution Authority Differs from User Authorization for the authority model, Capability-Scoped Background Operation for the end-to-end design, and the multi-tenant worker case study when one worker serves several tenant trust boundaries.

---

## P1 — Strong Follow-On Candidates

### 19. Your Security Check Passed. Then the World Changed.

- **Priority:** P1
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published November 5, 2026](../docs/articles/2026/security-check-passed-then-world-changed.md)
- **Permanent slug:** `security-check-passed-then-world-changed`

#### Reader / search problem

A security or policy check succeeds, but execution happens later after the resource, role, tenant, risk signal, policy, or environment may have changed. The team needs to know when the earlier decision remains usable and when the system must reevaluate. Typical questions include:

- How long can an authorization or approval be trusted?
- Which changes invalidate old authority, and which changes are only historical context?
- Should policy deployment, resource-version drift, role removal, or a changed incident posture block delayed execution?
- How can a system preserve the original decision without pretending it is still current?

#### Existing Learning support

- [Adaptive Risk Context, Freshness, and Drift](../docs/advanced/adaptive-risk-context-freshness-and-drift.md)
- [Policy Versioning and Decision Provenance](../docs/governance/policy-versioning-and-decision-provenance.md)
- [Scoped Capability and Host-Owned Execution](../docs/tutorials/scoped-capability-and-host-owned-execution.md)
- [Delayed Financial Payout and Ambiguous External Commit](../docs/case-studies/delayed-financial-payout-and-ambiguous-external-commit.md)

#### Article / curriculum distinction

The advanced material covers detailed risk provenance, policy identity, freshness rules, and drift. This article should turn the broader time-of-check/time-of-use problem into an approachable practitioner guide. It should follow one delayed operation, distinguish historical decision truth from current execution eligibility, classify changes that require rejection, reevaluation, or no action, and show how resource versions, expiry, and explicit freshness rules can bound reuse. It must not claim that every state change invalidates a decision, prescribe one universal lifetime, rewrite historical decisions when current conditions differ, or imply that reevaluation guarantees the external operation will succeed.

#### Natural deeper path

Lead to Policy Versioning and Decision Provenance for policy drift, Scoped Capability and Host-Owned Execution for bounded continuation authority, and Adaptive Risk Context, Freshness, and Drift when probabilistic observations or changing risk inputs matter.

---

### 20. Passing Authentication Does Not Make Input Trustworthy

- **Priority:** P1
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published November 7, 2026](../docs/articles/2026/authentication-does-not-make-input-trustworthy.md)
- **Permanent slug:** `authentication-does-not-make-input-trustworthy`

#### Reader / search problem

An application receives a valid authenticated request and downstream code begins treating its identifiers, tenant values, prices, resource state, or requested operation as trusted facts. The recurring misconception is:

> The caller is authenticated, so the request values are trustworthy.

The reader needs to separate identity proof, input validation, authoritative context, authorization, policy decisions, and execution authority.

#### Existing Learning support

- [Trust Boundaries and Least Privilege](../docs/security/trust-boundaries-and-least-privilege.md)
- [Policy Context and Explicit Decision Outcomes](../docs/tutorials/policy-context-and-explicit-decision-outcomes.md)
- [Role-Based, Claims-Based, and Capability-Based Authorization](../docs/architecture/role-based-claims-based-and-capability-based-authorization.md)
- [Typed AI Proposed Intent and Schema-Validation Boundaries](../docs/ai-integration/typed-ai-proposed-intent-and-schema-validation-boundaries.md)

#### Article / curriculum distinction

The trust-boundary and policy-context material provides the deeper architecture treatment, while the AI page shows an especially sharp form of untrusted proposed input. This article should start with an ordinary authenticated ASP.NET Core request, show how a valid identity can still submit malformed, stale, unauthorized, cross-tenant, or adversarial values, and map each concern to the component responsible for it. It should explain that authentication can make some identity claims authoritative without making every request field true. It must not imply that all token claims are attacker-controlled, collapse validation into authorization, prescribe duplicate database reads for every field, or treat an authenticated caller as inherently malicious.

#### Natural deeper path

Lead to Trust Boundaries and Least Privilege for authoritative-context reconstruction, Policy Context and Explicit Decision Outcomes for separating facts from decisions, and the typed-AI proposal page for the same boundary when proposed input originates from a model.

---

### 21. A Correlation ID Is Not a Distributed Audit Trail

- **Priority:** P1
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published November 8, 2026](../docs/articles/2026/correlation-id-is-not-distributed-audit-trail.md)
- **Permanent slug:** `correlation-id-is-not-distributed-audit-trail`

#### Reader / search problem

A .NET system carries one correlation identifier through an API, message broker, background worker, and downstream service, and the team assumes that searching its logs reconstructs reliable evidence of the decision and its effect. Typical questions include:

- Which identifier should remain stable across the workflow, and which identifiers belong to one message, decision, grant, attempt, or trace?
- What must each service record before and after an asynchronous handoff?
- Can sampled traces or ordinary application logs prove which policy allowed an operation or whether the final side effect occurred?
- How can teams link lifecycle evidence without copying sensitive payloads, credentials, or internal policy data across every boundary?

#### Existing Learning support

- [Your Audit Log Records the Story, Not the Decision](../docs/articles/2026/your-audit-log-is-not-evidence.md)
- [Event Sourcing, Audit Trails, and Governance Decision Provenance](../docs/architecture/event-sourcing-audit-trails-and-governance-decision-provenance.md)
- [AI Governance Observability and End-to-End Decision Tracing](../docs/ai-integration/ai-governance-observability-and-end-to-end-decision-tracing.md)
- [Distributed Acknowledgment and Continuation Workflows](../docs/advanced/distributed-acknowledgment-and-continuation-workflows.md)

#### Article / curriculum distinction

The existing audit comparison explains record models in depth, the observability page applies correlation to an AI governance pipeline, and the distributed-acknowledgment page covers a specialized continuation lifecycle. This article should use an ordinary API-to-queue-to-worker-to-service path to separate correlation from evidence. It should show how a stable workflow correlation identifier can connect records while decision, message, grant, attempt, trace, and outcome identities retain distinct meanings; distinguish sampled telemetry from durable decision and execution evidence; cover duplicate and out-of-order delivery; and explain when structured logs plus a database record are sufficient. It must not imply that a correlation identifier proves integrity, ordering, causality, authorization, exactly-once delivery, or execution; require event sourcing or a cryptographic ledger; or prescribe one universal schema, tracing product, or evidence store.

#### Natural deeper path

Lead to Your Audit Log Records the Story, Not the Decision for the evidence gap, the event-sourcing comparison for record-model selection, AI Governance Observability for trace and span relationships, and Distributed Acknowledgment and Continuation Workflows when a decision pauses and resumes across independent hosts.

---

### 22. An In-Memory Grant Store Is Not Distributed Replay Protection

- **Priority:** P1
- **Implementation issue:** [#476](https://github.com/AsiBackbone/Learning/issues/476)
- **Publication:** [Published November 11, 2026](../docs/articles/2026/in-memory-grant-store-is-not-distributed-replay-protection.md)
- **Permanent slug:** `in-memory-grant-store-is-not-distributed-replay-protection`

#### Reader / search problem

A capability or one-time grant works correctly with a thread-safe in-memory dictionary during development, but production introduces restarts, multiple replicas, concurrent consumers, expiration, cancellation, and an unavailable state store. Typical questions include:

- Why does a concurrent collection prevent process-local races without preventing two application instances from accepting the same grant?
- Which state transition must be atomic when use limits, expiration, cancellation, resource version, or attempt ownership matter together?
- How long must consumed, expired, or revoked grant state be retained?
- What should the execution boundary do when authoritative replay or revocation state is slow or unavailable?
- How can a team improve throughput without weakening the correctness rule that only one eligible claimant reaches the protected executor?

#### Existing Learning support

- [Replay Protection and Bounded-Use Authority](../docs/security/replay-protection-and-bounded-use.md)
- [Do You Need a Capability Token, or Are Roles and Claims Enough?](../docs/articles/2026/roles-claims-or-capability-token-dotnet.md)
- [Capability-Scoped Background Operation](../docs/case-studies/capability-scoped-background-operation.md)
- [Should Authorization Fail Open, Fail Closed, or Defer?](../docs/articles/2026/fail-open-fail-closed-or-defer.md)

#### Article / curriculum distinction

The replay-protection page is the deep security and distributed-systems treatment, while the capability article and background-operation case study explain the larger authority lifecycle. This article should be a shorter operational selection guide for the moment an in-memory teaching store approaches production. It should start with a two-replica race, distinguish expiration, consumption, cancellation, revocation, retention, and operation idempotency, compare process-local state with an authoritative conditional update or transaction, describe explicit behavior during store latency and outage, and identify which concurrency and restart invariants a production design must prove. It may discuss partitioning, caches, and cleanup only as tradeoffs around authoritative state. It must not claim a `ConcurrentDictionary`, distributed cache, lease, or token expiration creates distributed single-use semantics by itself; promise exactly-once execution; prescribe one database; or present a benchmark or fixed throughput target without measured implementation evidence.

#### Natural deeper path

Lead to Replay Protection and Bounded-Use Authority for atomic consumption and failure windows, the capability-selection article for deciding whether the infrastructure is justified at all, Capability-Scoped Background Operation for the queue-and-worker lifecycle, and Should Authorization Fail Open, Fail Closed, or Defer for store-outage policy.

---

### 23. Discovery Is Not Authorization: Using GitHub Issues to Govern AI-Assisted Development

- **Priority:** P1
- **Implementation issue:** Not opened; published directly from this backlog entry
- **Publication:** [Published October 26, 2026](../docs/articles/2026/discovery-is-not-authorization-ai-assisted-development.md)
- **Permanent slug:** `discovery-is-not-authorization-ai-assisted-development`

#### Reader / search problem

An AI coding agent starts from a bounded issue, then discovers a plausible defect, refactoring opportunity, security concern, or documentation gap that is relevant to the repository but not required by the assigned work. The team needs to preserve a useful discovery without silently expanding the agent's authority or losing the evidence that produced it. Typical questions include:

- When should an adjacent finding block the current issue, become a linked follow-on issue, remain a comment, or be discarded?
- How can an issue preserve intent, constraints, human corrections, acceptance criteria, and implementation evidence for both future maintainers and future agents?
- What context should a follow-on issue carry so readers can trace where the concern came from without copying the entire investigation?
- How do linked issues reduce duplicate investigation while keeping the original task reviewable?
- What should an agent do when a discovery may be urgent or security-sensitive but is outside its assigned scope?

#### Existing Learning support

- [A Passing Agent Diff Is Not Project Authority](../docs/articles/2026/a-passing-agent-diff-is-not-project-authority.md)
- [Architecture Decision Records Preserve Architectural Reasoning](../docs/aspnetcore/architecture-decision-records-preserve-architectural-reasoning.md)
- [Architecture Decision Record Lifecycle, Review, Deprecation, and Supersession](../docs/aspnetcore/architecture-decision-record-lifecycle-review-deprecation-and-supersession.md)

#### Article / curriculum distinction

The existing agent-authority article separates proposal, validation, authority, execution, and evidence across an AI-assisted pull-request workflow, while the ADR material explains how consequential architectural reasoning can survive beyond the original participants. This article should focus on the issue tracker as a shared human-and-machine decision ledger and on one narrower rule: **discovering adjacent work does not authorize performing it**. It should follow an `Issue A -> investigation -> concern B -> linked Issue B` example; show how the original issue acts as a bounded work order rather than a free-form prompt; distinguish a scope-blocking dependency from an optional improvement or separate defect; explain when to stop, comment, open or propose a linked issue, or escalate privately; and show how human comments refine direction while tests, CI, pull requests, and commits provide different evidence. It must not require an issue for every observation, treat untrusted issue text as executable authority, assume links eliminate duplicate work, encourage public disclosure of sensitive findings, claim that repository history is complete institutional memory, or imply that a human may accept work without review merely because an agent stayed within scope.

#### Natural deeper path

Lead to A Passing Agent Diff Is Not Project Authority for the broader proposal-to-evidence model, Architecture Decision Records Preserve Architectural Reasoning when a discovery leads to a consequential design choice, and the ADR lifecycle page when later evidence changes or supersedes that choice.

---

### 24. A Payment API Timeout Leaves the Outcome Unknown

- **Priority:** P1
- **Implementation issue:** [#477](https://github.com/AsiBackbone/Learning/issues/477); opened directly as an implementation issue rather than promoted from an earlier backlog entry
- **Publication:** [Published November 13, 2026](../docs/articles/2026/payment-api-timeout-unknown-outcome.md)
- **Permanent slug:** `payment-api-timeout-unknown-outcome`

#### Reader / search problem

A developer integrating a payment provider has to decide what the application does when the provider call times out after the provider may already have received the request. Typical questions include:

- If the call timed out, was the customer charged?
- Is it safe to retry, and with which idempotency key?
- What should be stored before the request is sent, so that a lost response or a crashed process can still be resolved?
- How long does the provider's idempotency guarantee last, and what happens after it ends?
- What should the customer, fulfillment, and support see while the outcome is unknown?

#### Existing Learning support

- [Delayed Financial Payout and Ambiguous External Commit](../docs/case-studies/delayed-financial-payout-and-ambiguous-external-commit.md)
- [An Allowed Decision Does Not Mean the Operation Succeeded](../docs/articles/2026/allowed-decision-does-not-mean-execution-succeeded.md)
- [Idempotency Does Not Prevent Authority Replay](../docs/articles/2026/idempotency-does-not-prevent-authority-replay.md)
- [Your Retry Logic May Be Replaying an Authorization Decision](../docs/articles/2026/retry-logic-may-replay-authorization-decision.md)

#### Article / curriculum distinction

The payout case study is the full treatment of an ambiguous external commit under scoped authority, atomic claims, leases, and a provider-enforced request expiry, while the decision/execution and idempotency articles separate decision truth, authority replay, and provider keys. This article should stay centered on recovery after an ambiguous external commit for a developer who has none of that vocabulary: a lost response, a persisted operation ID and idempotency key, provider lookup or reconciliation, and when resending with the original key is safe under the provider's contract, with an unknown outcome treated as its own state. It must not claim exactly-once payments, present one provider's retention or replay semantics as universal, treat "not found" as proof of no charge, or offer payment-processing, financial, or compliance advice.

#### Natural deeper path

Lead to An Allowed Decision Does Not Mean the Operation Succeeded for decision versus execution truth, the payout case study for the same ambiguity under delayed execution authority, Idempotency Does Not Prevent Authority Replay for provider keys versus authority, and Your Retry Logic May Be Replaying an Authorization Decision for retries that outlive the original request. Implementation detail that review showed would overwhelm the argument, such as the full schema, notification deduplication, the outbox, escalations, and the test matrix, lives in the companion [Payment Attempt Recovery in ASP.NET Core: An Implementation Reference](../docs/aspnetcore/payment-attempt-recovery-implementation-reference.md).

---

### 25. Canceling a Queued Job Can Race With Execution

- **Priority:** P1
- **Implementation issue:** [#478](https://github.com/AsiBackbone/Learning/issues/478); opened directly as an implementation issue rather than promoted from an earlier backlog entry
- **Publication:** [Published November 14, 2026](../docs/articles/2026/revoke-job-after-it-enters-queue.md)
- **Permanent slug:** `revoke-job-after-it-enters-queue`

#### Reader / search problem

An operator cancels a queued background job, such as an export, while a worker is already picking it up, and the job runs anyway. Typical questions include:

- Why did a job run after the console said it was canceled?
- Is deleting the queue message enough to cancel a job?
- What decides whether cancellation or the worker's start wins when they happen at the same moment?
- What can cancellation still do after the job has started, and when is it too late?
- What should be recorded, and told to the operator, when cancellation loses?

#### Existing Learning support

- [A Background Job Should Not Inherit Everything the User Could Do](../docs/articles/2026/background-job-should-not-inherit-user-authority.md)
- [Your Security Check Passed. Then the World Changed.](../docs/articles/2026/security-check-passed-then-world-changed.md)
- [An In-Memory Grant Store Is Not Distributed Replay Protection](../docs/articles/2026/in-memory-grant-store-is-not-distributed-replay-protection.md) (#476), as related reading on distributed grant consumption
- [Capability-Scoped Background Operation](../docs/case-studies/capability-scoped-background-operation.md)

#### Article / curriculum distinction

The background-job article establishes that a queue message is not authority and that the worker claims a job conditionally, and the security-check article develops check-then-claim against changing facts. The capability case study defines the revocation-versus-claim race for a portable grant. This article should stay centered on cancellation and claim ownership for an ordinary job row: a concrete race between an operator and a worker, the difference between broker delivery, current job state, authority to start, and execution already underway, a conditional claim that makes the pre-start cutoff explicit, a second cutoff before the first irreversible effect, and what to record when cancellation loses. It must not claim that broker message deletion cancels a job, that cancellation can recall an effect already delivered, that timestamps from different hosts decide the winner, or that every job needs stop requests and watchers.

#### Natural deeper path

Lead to A Background Job Should Not Inherit Everything the User Could Do for what the job carries and how the worker re-checks authority before it claims, Your Security Check Passed. Then the World Changed. for check-then-claim and facts outside the claimed row, An In-Memory Grant Store Is Not Distributed Replay Protection and the capability case study for revocation racing consumption of a grant, and A Payment API Timeout Leaves the Outcome Unknown for an external call interrupted after the point of no return. Implementation detail that review showed would overwhelm the argument, such as single-statement claims, leases and recovery, the outbox and sweeper, the complete worker and cancellation methods, and the wider test matrix, lives in the companion [Queued Job Cancellation and Recovery in ASP.NET Core: An Implementation Reference](../docs/aspnetcore/queued-job-cancellation-recovery-implementation-reference.md).

### 26. Task.Run Does Not Make ASP.NET Core Work Durable

- **Priority:** P1
- **Implementation issue:** [#503](https://github.com/AsiBackbone/Learning/issues/503); opened directly as an implementation issue rather than promoted from an earlier backlog entry
- **Publication:** [Published November 17, 2026](../docs/articles/2026/task-run-does-not-make-aspnet-core-work-durable.md)
- **Permanent slug:** `task-run-does-not-make-aspnet-core-work-durable`

#### Reader / search problem

An ASP.NET Core endpoint starts slow work with `Task.Run`, discards the task, and returns a response, and some of that work silently never happens. Typical questions include:

- Is fire-and-forget `Task.Run` safe in an ASP.NET Core controller or minimal API endpoint?
- Why does my background code throw `ObjectDisposedException` for the `DbContext`?
- What happens to background work during a deployment, recycle, or crash?
- Is a `BackgroundService` with a `Channel<T>` durable?
- What does returning `202 Accepted` actually promise?

#### Existing Learning support

- [How to Test That a Denied Operation Never Executes](../docs/articles/2026/test-denied-operation-never-executes.md), which identifies fire-and-forget dispatch as a side effect but does not teach background-work durability
- [A Background Job Should Not Inherit Everything the User Could Do](../docs/articles/2026/background-job-should-not-inherit-user-authority.md)
- [Canceling a Queued Job Can Race With Execution](../docs/articles/2026/revoke-job-after-it-enters-queue.md)
- [Your Retry Logic May Be Replaying an Authorization Decision](../docs/articles/2026/retry-logic-may-replay-authorization-decision.md)

#### Article / curriculum distinction

Existing material assumes the reader already has a durable job and asks about authority, cancellation, and retries after the asynchronous boundary. This article is the beginner-to-intermediate step before those: it separates thread-pool scheduling, host-managed execution, and durable acceptance; shows why detached work needs its own dependency-injection scope; builds a bounded in-memory queue with backpressure, failure recording, and an honest shutdown; tests a full queue, a failed item, and work pending at shutdown; and explains what `202 Accepted` promises. It must not claim that `Task.Run` is universally wrong, that a `BackgroundService` or in-memory channel is durable, that graceful shutdown runs after every failure, or that every piece of background work needs a durable queue, and it must not become a broker comparison.

#### Natural deeper path

Lead to A Background Job Should Not Inherit Everything the User Could Do for the identity a job should carry, Canceling a Queued Job Can Race With Execution for conditional claims and recovery once the job is durable, and A Payment API Timeout Leaves the Outcome Unknown and Your Retry Logic May Be Replaying an Authorization Decision for interrupted external calls and retries.

### 27. Your Dependency Injection Lifetime Is an Ownership Decision

- **Priority:** P1
- **Implementation issue:** [#504](https://github.com/AsiBackbone/Learning/issues/504); opened directly as an implementation issue rather than promoted from an earlier backlog entry
- **Publication:** [Published November 19, 2026](../docs/articles/2026/dependency-injection-lifetime-is-ownership-decision.md)
- **Permanent slug:** `dependency-injection-lifetime-is-ownership-decision`

#### Reader / search problem

ASP.NET Core makes `AddTransient`, `AddScoped`, and `AddSingleton` easy to write, so lifetime selection is often treated as registration syntax or a performance toggle. Typical questions include:

- Should this service be transient, scoped, or singleton?
- What does "Cannot consume scoped service from singleton" mean, and why does it appear only in Development?
- Why does my singleton's `DbContext` return stale data or throw "a second operation was started on this context"?
- How do I use a `DbContext` from a `BackgroundService`?
- Who disposes injected services, and should I dispose them myself?

#### Existing Learning support

- [Data-Access Boundaries and Transaction Reasoning with EF Core](../docs/aspnetcore/data-access-boundaries-and-transaction-reasoning.md), which states that a `DbContext` is not a singleton cache and is not thread-safe
- [A Background Job Should Not Inherit Everything the User Could Do](../docs/articles/2026/background-job-should-not-inherit-user-authority.md), which creates an explicit scope inside a `BackgroundService`
- [Policy as Code in ASP.NET Core Without Overengineering](../docs/articles/2026/policy-as-code-aspnet-core-without-overengineering.md), which warns that an authorization handler using a scoped `DbContext` must not be a singleton
- [Task.Run Does Not Make ASP.NET Core Work Durable](../docs/articles/2026/task-run-does-not-make-aspnet-core-work-durable.md), which shows detached work failing on the request's disposed `DbContext`

#### Article / curriculum distinction

Existing material contains local cautions about lifetimes, not an explanation of why the rules exist. This article connects service lifetime to sharing, request boundaries, mutable state, thread safety, disposal, hosted services, and tests, and gives readers a decision guide based on state ownership. It must not present one lifetime as the default answer, become a general dependency-injection tutorial or container comparison, claim that singleton means global business state or that transient means thread-safe, recommend resolving arbitrary services from `IServiceProvider`, imply that creating a scope makes background work durable, or make unmeasured performance claims.

#### Natural deeper path

Lead to Task.Run Does Not Make ASP.NET Core Work Durable for work that outlives the request, A Background Job Should Not Inherit Everything the User Could Do for the identity a job's scope should carry, Data-Access Boundaries and Transaction Reasoning with EF Core for the `DbContext` as a unit of work, and Policy as Code in ASP.NET Core Without Overengineering for authorization handler lifetimes.

### 28. Stop Creating an HttpClient for Every Request

- **Priority:** P1
- **Implementation issue:** [#505](https://github.com/AsiBackbone/Learning/issues/505); opened directly as an implementation issue rather than promoted from an earlier backlog entry
- **Publication:** [Published November 20, 2026](../docs/articles/2026/stop-creating-httpclient-for-every-request.md)
- **Permanent slug:** `stop-creating-httpclient-for-every-request`

#### Reader / search problem

`HttpClient` implements `IDisposable`, so developers create and dispose one per operation, and the common correction, one static client, has its own failure. Typical questions include:

- Should `HttpClient` be created per request, or be static or a singleton?
- Why does my service throw `SocketException` or run out of ports under load when the remote API is healthy?
- Why does my static `HttpClient` keep calling old servers after a DNS change?
- What is the difference between `IHttpClientFactory`, named clients, and typed clients, and can I inject a typed client into a singleton?
- Is it safe to change `DefaultRequestHeaders` for each request, and why do pooled handlers lose cookies?

#### Existing Learning support

- [Your Retry Logic May Be Replaying an Authorization Decision](../docs/articles/2026/retry-logic-may-replay-authorization-decision.md), which configures an `HttpClient` resilience handler and separates resends from current permission
- [Should Authorization Fail Open, Fail Closed, or Defer?](../docs/articles/2026/fail-open-fail-closed-or-defer.md), which uses a typed policy client with a standard resilience pipeline
- [Payment Attempt Recovery Implementation Reference](../docs/aspnetcore/payment-attempt-recovery-implementation-reference.md), which registers a typed provider client and replaces `HttpClient.Timeout` with a per-call budget
- [Your Dependency Injection Lifetime Is an Ownership Decision](../docs/articles/2026/dependency-injection-lifetime-is-ownership-decision.md), which explains captive dependencies and scopes in hosted services

#### Article / curriculum distinction

Existing material uses typed clients and `AddHttpClient` without explaining the connection-lifetime model behind them. This article separates client, handler, connection, DNS, and request lifetimes, presents both supported strategies, a long-lived client with an intentional `PooledConnectionLifetime` and short-lived clients from `IHttpClientFactory`, and covers request-specific headers, cookie behavior under pooled handlers, separate clients for separate trust configurations, and handler-based tests. It must not claim that `IHttpClientFactory` is the only correct strategy or that a static client with default settings follows DNS changes, share one client across unrelated trust, proxy, certificate, or cookie boundaries, put caller-specific values in shared defaults, become a resilience or Polly guide, or present lifetime values as more than illustrative.

#### Natural deeper path

Lead to Your Dependency Injection Lifetime Is an Ownership Decision for typed clients captured by singletons, Your Retry Logic May Be Replaying an Authorization Decision for resilience handlers, Should Authorization Fail Open, Fail Closed, or Defer? for transport failures of an authorization dependency, and A Payment API Timeout Leaves the Outcome Unknown with its implementation reference for timeouts on calls with side effects.

---

## Outstanding Candidates — Basic to Intermediate

All candidates 1–28 above are marked published, and candidates 29, 30, and 31 are now published as well. The six candidates below extend the practical ASP.NET Core foundations introduced by articles 26–28. Each candidate now has a dedicated implementation issue linked below. The proposed order moves from request behavior and public errors to configuration, diagnostics, persistence, and testing.

### 29. Why Moving ASP.NET Core Middleware Breaks Your Endpoint

- **Priority:** P0
- **Level:** Basic to intermediate
- **Implementation issue:** [#518](https://github.com/AsiBackbone/Learning/issues/518)
- **Publication order:** 1 of 6
- **Publication:** [Published November 22, 2026](../docs/articles/2026/moving-aspnet-core-middleware-breaks-endpoint.md)
- **Permanent slug:** `moving-aspnet-core-middleware-breaks-endpoint`

#### Reader / search problem

An endpoint works until a middleware registration moves, and now authorization fails, an exception escapes, or request logging disappears. Why does the same middleware behave differently in a different position, and how can a developer find the ordering dependency?

#### Existing Learning support

- [Middleware Ordering Changes Behavior](../docs/aspnetcore/middleware-ordering-changes-behavior.md)
- [Centralized Error Handling and Problem Details](../docs/aspnetcore/centralized-error-handling-and-problem-details.md)

#### Article / curriculum distinction

The tutorial covers the full dependency model and several middleware categories. This article should use one small endpoint and a visible request/response trace to explain wrapping, reverse response order, and short-circuiting. Break and repair an exception-handler placement and an authorization dependency, then show focused integration assertions for the observed behavior. Account for Minimal API automatic middleware where relevant. It must not prescribe one universal pipeline, imply that every middleware always calls the next delegate, or grow into a reverse-proxy, CORS, or rate-limiting survey.

#### Natural deeper path

Lead to Middleware Ordering Changes Behavior for the complete dependency graph and Centralized Error Handling and Problem Details for the public error boundary.

---

### 30. Return Useful API Errors Without Leaking Exception Details

- **Priority:** P0
- **Level:** Basic to intermediate
- **Implementation issue:** [#519](https://github.com/AsiBackbone/Learning/issues/519)
- **Publication order:** 2 of 6
- **Publication:** [Published December 3, 2026](../docs/articles/2026/useful-api-errors-without-exception-details.md)
- **Permanent slug:** `useful-api-errors-without-exception-details`

#### Reader / search problem

An API returns either an unhelpful generic error or a stack trace containing internal details. How can clients receive a stable, actionable error while operators retain enough information to diagnose the failure?

#### Existing Learning support

- [Centralized Error Handling and Problem Details](../docs/aspnetcore/centralized-error-handling-and-problem-details.md)
- [Structured Logging Without Sensitive-Data Sprawl](../docs/aspnetcore/structured-logging-without-sensitive-data-sprawl.md)

#### Article / curriculum distinction

The tutorial defines the broader application and governance error boundary. This article should build a small public error contract: distinguish an expected validation or not-found result from an unexpected exception, return safe Problem Details, and connect a public trace identifier to one internal diagnostic event. Test status, content type, stable fields, and the absence of a deliberately planted sensitive value. Explain that an HTTP error can occur without an exception and that a started response cannot simply be replaced. It must not turn every domain outcome into an exception, expose exception messages by default, claim Problem Details automatically standardizes application error codes, or become a full error taxonomy.

#### Natural deeper path

Lead to Centralized Error Handling and Problem Details for mapping choices and Structured Logging Without Sensitive-Data Sprawl for internal diagnostics.

---

### 31. Catch Broken ASP.NET Core Configuration Before the First Request

- **Priority:** P0
- **Level:** Basic to intermediate
- **Implementation issue:** [#520](https://github.com/AsiBackbone/Learning/issues/520)
- **Publication order:** 3 of 6
- **Publication:** [Published December 5, 2026](../docs/articles/2026/validate-aspnet-core-configuration-before-first-request.md)
- **Permanent slug:** `validate-aspnet-core-configuration-before-first-request`

#### Reader / search problem

An application deploys successfully but fails only when a user reaches a feature whose setting is missing or malformed. Why did startup succeed, which configuration value actually won, and which settings should be validated before serving traffic?

#### Existing Learning support

- [Secure-by-Default ASP.NET Core Configuration](../docs/aspnetcore/secure-by-default-configuration.md)

#### Article / curriculum distinction

The tutorial treats configuration as a broad architectural trust boundary. This article should follow one optional outbound integration from layered providers to typed options, conditional validation, and `ValidateOnStart`. Demonstrate a higher-precedence override, a disabled feature that can start without its endpoint, and an enabled feature that fails startup when its required endpoint is invalid. Keep diagnostics free of secret values. It must not fail startup for every optional setting, imply startup validation governs later reloads automatically, treat successful shape validation as proof that a remote service is reachable or trustworthy, or present environment variables or development Secret Manager as production secret vaults.

#### Natural deeper path

Lead to Secure-by-Default ASP.NET Core Configuration for failure-mode selection, secret custody, and ownership of configuration invariants.

---

### 32. Stop Logging Entire Request Objects to Debug One Failure

- **Priority:** P1
- **Level:** Basic to intermediate
- **Implementation issue:** [#521](https://github.com/AsiBackbone/Learning/issues/521)
- **Publication order:** 4 of 6
- **Publication:** [Published December 13, 2026](../docs/articles/2026/stop-logging-entire-request-objects.md)
- **Permanent slug:** `stop-logging-entire-request-objects`

#### Reader / search problem

A developer adds a request-object dump to investigate a failure and starts collecting credentials, personal data, or large payloads. How can the same diagnostic question be answered with a small, searchable event?

#### Existing Learning support

- [Structured Logging Without Sensitive-Data Sprawl](../docs/aspnetcore/structured-logging-without-sensitive-data-sprawl.md)
- [A Correlation ID Is Not a Distributed Audit Trail](../docs/articles/2026/correlation-id-is-not-distributed-audit-trail.md)

#### Article / curriculum distinction

The logging tutorial covers event design, levels, cardinality, retention, and multiple diagnostic boundaries. This article should replace one unsafe object dump with an explicit allowlist of useful properties, a stable message template, and an appropriate scope. Show that structured properties support queries but do not make their values safe; identifiers can still be sensitive. Use a captured-log assertion with a sentinel secret to demonstrate the intended omission without claiming comprehensive leak detection. Keep the focus on collection minimization rather than the existing correlation article's evidence model. It must not claim redaction makes arbitrary body logging safe, introduce a logging-provider comparison, or imply operational logs establish authorization or compliance.

#### Natural deeper path

Lead to Structured Logging Without Sensitive-Data Sprawl for the complete event policy and A Correlation ID Is Not a Distributed Audit Trail for the limits of diagnostic linkage.

---

### 33. Do You Need an Explicit EF Core Transaction for This Save?

- **Priority:** P1
- **Level:** Intermediate
- **Implementation issue:** [#522](https://github.com/AsiBackbone/Learning/issues/522)
- **Publication order:** 5 of 6
- **Publication:** [Published December 16, 2026](../docs/articles/2026/when-explicit-ef-core-transaction-needed.md)
- **Permanent slug:** `when-explicit-ef-core-transaction-needed`

#### Reader / search problem

An application saves a parent and its children, or makes two separate saves, and the developer is unsure whether to add `BeginTransactionAsync`. Which writes already succeed or fail together, and where should the unit of work end?

#### Existing Learning support

- [Data-Access Boundaries and Transaction Reasoning with EF Core](../docs/aspnetcore/data-access-boundaries-and-transaction-reasoning.md)
- [Your Dependency Injection Lifetime Is an Ownership Decision](../docs/articles/2026/dependency-injection-lifetime-is-ownership-decision.md)

#### Article / curriculum distinction

The data-access tutorial spans governance stores, interceptors, distributed effects, and recovery. This article should stay with an ordinary relational parent/child mutation: state the invariant, prefer one `SaveChangesAsync` where sufficient, contrast two independent saves, and introduce an explicit transaction only when the local invariant requires it. Show a forced second-write failure and assert persisted state using a fresh context. Make provider transaction support and execution-strategy interaction explicit. It must not equate a request scope with a transaction, claim atomic writes prevent every concurrency race, hold a transaction open during human review or an HTTP call, or imply a database rollback undoes a remote side effect.

#### Natural deeper path

Lead to Data-Access Boundaries and Transaction Reasoning with EF Core for wider persistence ownership and external failure windows, and the dependency-injection article for context lifetime.

---

### 34. Your EF Core InMemory Test Passed. What Did It Prove?

- **Priority:** P1
- **Level:** Intermediate
- **Implementation issue:** [#523](https://github.com/AsiBackbone/Learning/issues/523)
- **Publication order:** 6 of 6
- **Publication:** [Published December 24, 2026](../docs/articles/2026/ef-core-inmemory-test-what-it-proves.md)
- **Permanent slug:** `ef-core-inmemory-test-what-it-proves`

#### Reader / search problem

A repository test passes against EF Core InMemory, but production rejects a write, translates a query differently, or leaves partial state. Which tests need relational behavior, and when is SQLite still insufficient?

#### Existing Learning support

- [Data-Access Boundaries and Transaction Reasoning with EF Core](../docs/aspnetcore/data-access-boundaries-and-transaction-reasoning.md)
- [How to Test That a Denied Operation Never Executes](../docs/articles/2026/test-denied-operation-never-executes.md)

#### Article / curriculum distinction

The data-access tutorial includes provider-testing guidance within a much wider architecture treatment. This article should choose a test double from the invariant being asserted: keep pure application-rule tests small, demonstrate one relational constraint or rollback invariant with SQLite, and identify a query, concurrency, or migration behavior that requires the production provider. Explain SQLite in-memory connection lifetime and isolate test databases. Candidate 33 teaches transaction ownership; this candidate teaches what a test environment can substantiate. It must not call SQLite equivalent to the production database, require containers for every test, claim an object mock proves database behavior, or become a general EF Core testing course.

#### Natural deeper path

Lead to Data-Access Boundaries and Transaction Reasoning with EF Core for provider-specific guarantees and How to Test That a Denied Operation Never Executes for choosing assertions that prove the intended invariant.

---

## Advisory-Driven Publications

Candidates in this section were opened directly as implementation issues because current servicing guidance made them urgent. Their priority is editorial; it does not claim that Learning or any organization repository contains the vulnerability being discussed.

### 35. Updating .NET Did Not Fix the Code Your Template Generated

- **Priority:** P1 (publish first)
- **Level:** Intermediate
- **Implementation issue:** [#531](https://github.com/AsiBackbone/Learning/issues/531)
- **Publication:** [Published November 24, 2026](../docs/articles/2026/updating-dotnet-does-not-fix-generated-code.md)
- **Permanent slug:** `updating-dotnet-does-not-fix-generated-code`

#### Reader / search problem

A team applies the latest .NET runtime or SDK update and reports its service as remediated, but the application contains previously generated Identity, UI, or scaffolded code, app-local packages, or customized template output that need separate repair, rebuild, and redeployment. Who owns each repair, and what evidence shows it reached production?

#### Existing Learning support

- [Software Supply-Chain Integrity for .NET Repositories](../docs/security/software-supply-chain-integrity-for-dotnet-repositories.md)
- [A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy](../docs/articles/2026/ci-badge-does-not-prove-package-integrity.md)
- [You Don't Need to Roll Back What You Never Merged](../docs/articles/2026/you-dont-need-to-roll-back-what-you-never-merged.md)

#### Article / curriculum distinction

The migration article covers isolating a platform-generation change, not servicing evidence, and [#530](https://github.com/AsiBackbone/Learning/issues/530) covers file-level reconciliation of old and new generated baselines. This article covers security ownership, remediation classification, and evidence when a vendor patch does not modify application-owned source, using the November 2026 ASP.NET Core advisories as a per-CVE case study. It must not claim that every advisory or every template is affected, imply that a runtime-only fix is always insufficient, recommend overwriting customized source, or present passing CI as a security certification.

#### Natural deeper path

Lead to Software Supply-Chain Integrity for .NET Repositories for what dependency tooling can establish, A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy for evidence discipline, and You Don't Need to Roll Back What You Never Merged for planned baseline reconciliation.

---

## Companion Publications

Candidates in this section were opened directly as implementation issues to complete a topic that an existing article introduced but deliberately left out of scope.

### 36. How to Update a Scaffolded .NET Application Without Overwriting Your Code

- **Priority:** P2
- **Level:** Intermediate
- **Implementation issue:** [#530](https://github.com/AsiBackbone/Learning/issues/530)
- **Publication:** [Published November 27, 2026](../docs/articles/2026/updating-a-dotnet-template-without-overwriting-customizations.md)
- **Permanent slug:** `updating-a-dotnet-template-without-overwriting-customizations`

#### Reader / search problem

An application was generated with `dotnet new` and customized for months or years, and a newer template release changes generated files, defaults, and dependencies, and stops generating some files. Rerunning `dotnet new --force` over the application overwrites intentional changes and leaves no trustworthy record of upstream deletions. How can a team bring the template's changes in safely and reviewably?

#### Existing Learning support

- [You Don't Need to Roll Back What You Never Merged](../docs/articles/2026/you-dont-need-to-roll-back-what-you-never-merged.md)
- [Updating .NET Did Not Fix the Code Your Template Generated](../docs/articles/2026/updating-dotnet-does-not-fix-generated-code.md)

#### Article / curriculum distinction

The LTS migration article covers the baseline A / application delta / baseline B model, isolated candidates, adoption criteria, and rollback boundaries. This article covers the file-level mechanics of one refresh: provenance, independent old and new generation, option and determinism checks, the added/changed/deleted delta, `.gitattributes` normalization and patch-versus-staging behavior, merge, cherry-pick, patch, and manual integration tradeoffs, lock-file regeneration, EF Core migration cautions, and separate baseline and integration validation, with a small fictional template verified end to end. It must not present one Git technique as universally best, suggest destructive mirroring outside an isolated worktree, claim that normalization proves byte-for-byte determinism, recommend regenerating or discarding historical migrations, or copy the ReferenceApplication runbook.

#### Natural deeper path

Lead to You Don't Need to Roll Back What You Never Merged for platform-generation migrations, Updating .NET Did Not Fix the Code Your Template Generated for security repairs to generated source, and ReferenceApplication's NCAT baseline refresh walkthrough for one complete operational runbook.

---

## Current-Practice Publications

Candidates in this section were opened directly as implementation issues because a current protocol or platform change made an existing Learning theme newly concrete. A product named in such an article is one optional reference, not a requirement.

### 37. You Approved an MCP Tool Yesterday. What Changed Before It Ran?

- **Priority:** P2 (publish after entry 35)
- **Level:** Intermediate
- **Implementation issue:** [#532](https://github.com/AsiBackbone/Learning/issues/532)
- **Publication:** [Published November 30, 2026](../docs/articles/2026/mcp-tool-definition-changed-after-approval.md)
- **Permanent slug:** `mcp-tool-definition-changed-after-approval`

#### Reader / search problem

A .NET host discovers an MCP server and approves a tool by its name, description, input schema, and server. Later the server changes the definition, or a response contains instruction-like text, and the model-visible catalog and the host's execution boundary no longer rest on the same assumptions. What should be checked at approval, at each call, and on each response?

#### Existing Learning support

- [Agent and Tool Authorization Models and Host-Owned Execution](../docs/architecture/agent-and-tool-authorization-models-and-host-owned-execution.md) ([#178](https://github.com/AsiBackbone/Learning/issues/178))
- [How Application Architecture Complements Microsoft.AgentGovernance](../docs/articles/2026/application-architecture-complements-microsoft-agent-governance.md) ([#391](https://github.com/AsiBackbone/Learning/issues/391))
- [What Should an AI Tool Gateway Validate Before Execution?](../docs/articles/2026/validate-ai-tool-call-before-execution.md)

#### Article / curriculum distinction

Those pages cover authorization models, host-owned execution, where a governance verdict fits, and full call validation. This article covers drift between the reviewed tool contract and the contract in use at call time: a trust inventory, what definition fingerprints and canonicalization can and cannot prove, catalog approval versus call authorization versus response handling, which changes fail closed, untrusted tool output, and decision records without secrets, with a small tested host-side example. It must not equate a description with authority, present a fingerprint as proof of server trust or behavior, present Microsoft's toolkit as universal or as a certification, claim that scanning or sanitization eliminates prompt injection, or depend on AsiBackbone.

#### Natural deeper path

Lead to Why an AI Tool Call Is a Proposal, Not Authority for the authority model, Agent and Tool Authorization Models and Host-Owned Execution for execution ownership, Your Security Check Passed. Then the World Changed. for the general time-of-check problem, and A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy for what provenance can establish about pinned server packages.

### 38. Your ASP.NET Core Request Timed Out. Did the Work Stop?

- **Priority:** P1
- **Level:** Intermediate
- **Implementation issue:** [#586](https://github.com/AsiBackbone/Learning/issues/586)
- **Publication:** [Published December 28, 2026](../docs/articles/2026/aspnet-core-request-timeout-does-not-stop-work.md)
- **Permanent slug:** `aspnet-core-request-timeout-does-not-stop-work`

#### Reader / search problem

A client disconnects or a request timeout fires, and the logs suggest that the request is over, but a downstream call may still be running and holding resources. If several requests share one lookup, canceling one of them must not take the result away from the others. Which token belongs where, and how do you know that the work stopped?

#### Existing Learning support

- [Middleware Ordering Changes Behavior](../docs/aspnetcore/middleware-ordering-changes-behavior.md)
- [Centralized Error Handling and Problem Details](../docs/aspnetcore/centralized-error-handling-and-problem-details.md)
- [Task.Run Does Not Make ASP.NET Core Work Durable](../docs/articles/2026/task-run-does-not-make-aspnet-core-work-durable.md)
- [Stop Creating an HttpClient for Every Request](../docs/articles/2026/stop-creating-httpclient-for-every-request.md)

#### Article / curriculum distinction

Those pages cover pipeline placement, error responses, background-work durability, and client lifetime. This article covers cancellation ownership: request-owned work with a propagated token and a dependency budget, shared work with an independent lifetime and cancelable waits, and what a deadline includes. It must not present open upstream issues as resolved or universal, prescribe one middleware order, treat cancellation as rollback, recommend `CancellationToken.None` as a general fix, or grow into a cache library.

#### Natural deeper path

Lead to Middleware Ordering Changes Behavior for placement, Centralized Error Handling and Problem Details for responses, Task.Run Does Not Make ASP.NET Core Work Durable for work that must survive the process, and A Payment API Timeout Leaves the Outcome Unknown for writes whose result was never confirmed.

### 39. Your EF Core Query Filter Hides Deleted Rows. Does It Still Isolate Tenants?

- **Priority:** P1
- **Level:** Intermediate
- **Implementation issue:** [#589](https://github.com/AsiBackbone/Learning/issues/589)
- **Publication:** [Published December 30, 2026](../docs/articles/2026/ef-core-query-filters-soft-delete-tenant-isolation.md)
- **Permanent slug:** `ef-core-query-filters-soft-delete-tenant-isolation`

#### Reader / search problem

A shared application hides soft-deleted rows and limits every query to one tenant with EF Core query filters. An archive view has to show deleted rows, so a developer lifts the filters, and the tenant filter goes with them. A test with one tenant still passes. How do you relax one rule without relaxing the other, and how do you show that tenants stay separate?

#### Existing Learning support

- [Where Should Authorization Live in a .NET Application?](../docs/articles/2026/where-authorization-should-live-dotnet-application.md)
- [Data-Access Boundaries and Transaction Reasoning with EF Core](../docs/aspnetcore/data-access-boundaries-and-transaction-reasoning.md)
- [Your EF Core InMemory Test Passed. What Did It Prove?](../docs/articles/2026/ef-core-inmemory-test-what-it-proves.md)
- [Passing Authentication Does Not Make Input Trustworthy](../docs/articles/2026/authentication-does-not-make-input-trustworthy.md)

#### Article / curriculum distinction

Those pages place query filters among other enforcement points, explain data-access boundaries, compare test providers, and treat identifiers as untrusted input. This article covers filter composition: named and unnamed filters, one narrow exception, and two-tenant regression evidence. It must not equate query filtering with authorization, write validation, or database-level isolation, present an upstream feature request as a security advisory, or grow into a multi-tenancy framework.

#### Natural deeper path

Lead to Where Should Authorization Live in a .NET Application? for placing the archive decision, Passing Authentication Does Not Make Input Trustworthy for tenant selection, Your EF Core InMemory Test Passed. What Did It Prove? for the test environment, and Data-Access Boundaries and Transaction Reasoning with EF Core for the wider boundary.

### 40. From Writing Code to Directing AI Agent Sprints: What Stays the Developer's Job?

- **Priority:** P1
- **Level:** Beginner to intermediate
- **Implementation issue:** [#591](https://github.com/AsiBackbone/Learning/issues/591)
- **Publication:** [Published January 1, 2027](../docs/articles/2027/from-writing-code-to-directing-ai-agent-sprints.md)
- **Permanent slug:** `from-writing-code-to-directing-ai-agent-sprints`

#### Reader / search problem

AI coding agents can plan, implement, test, and open pull requests. What is left for the developer, is that person now a Scrum Master for agents, and which decisions should not be delegated?

#### Existing Learning support

- [Discovery Is Not Authorization: Using GitHub Issues to Govern AI-Assisted Development](../docs/articles/2026/discovery-is-not-authorization-ai-assisted-development.md)
- [A Passing Agent Diff Is Not Project Authority](../docs/articles/2026/a-passing-agent-diff-is-not-project-authority.md)
- [Why an AI Tool Call Is a Proposal, Not Authority](../docs/articles/2026/why-ai-tool-call-is-only-a-proposal.md)

#### Article / curriculum distinction

Those articles cover the scope of one issue, the evidence behind one pull request, and tool calls inside an application. This article covers the developer's role, team responsibilities, and plausible adoption scenarios. It must label forecasts, avoid productivity and job-displacement claims that its sources do not support, and not present the illustrative sprint as a proven process.

#### Natural deeper path

Lead to Discovery Is Not Authorization for writing bounded work orders, A Passing Agent Diff Is Not Project Authority for what automated checks miss, Why an AI Tool Call Is a Proposal, Not Authority for the runtime version of the boundary, and How to Test That a Denied Operation Never Executes for checking effects instead of responses.

---

## Promotion and Publication Workflow

Keep planning, implementation, and publication as separate states:

```text
Candidate in this backlog
        ↓
Maintainer selects candidate
        ↓
Dedicated implementation issue
        ↓
Article drafted under docs/articles/<year>/<slug>.md
        ↓
Documentation / link / feed validation
        ↓
Published permanent article URL
```

When promoting a candidate:

1. Open a dedicated implementation issue instead of treating this backlog item as the implementation ticket.
2. Restate the concrete reader/search problem in ordinary practitioner terminology.
3. Confirm which existing Learning pages are source material and what the standalone article adds that those pages do not.
4. Refine the working title and candidate slug before publication; do not infer search demand solely from internal vocabulary or page-count goals.
5. Keep the article useful without `AsiBackbone` adoption or curriculum prerequisites.
6. Use the contextual-linking convention in `CONTRIBUTING.md` to select a small number of natural deeper destinations.
7. Publish with the existing metadata contract and permanent year/slug path.
8. Record the dedicated issue number in this backlog and remove or mark the candidate as published when the permanent article is live.

### Publication Contract Reminder

A selected standalone article continues to use the existing frontmatter contract:

```yaml
---
title:
description:
author:
published: "YYYY-MM-DD"
summary:
feed: true
x_hashtags:
  - DotNet
  - SoftwareArchitecture
---
```

`x_hashtags` is optional and defaults to `#DotNet` when omitted. When present, it must include `DotNet` and may include one allowed topical value; see the canonical contract for the complete list.

The permanent source path is:

```text
docs/articles/<year>/<slug>.md
```

which publishes as:

```text
https://asibackbone.github.io/Learning/articles/<year>/<slug>.html
```

The publication contract, canonical-host guidance, permanent-path rule, and full article checklist remain defined in [CONTRIBUTING.md](../CONTRIBUTING.md#publishing-authored-articles).

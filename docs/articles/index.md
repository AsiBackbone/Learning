---
description: Browse standalone AsiBackbone Learning technical articles published at stable year-and-slug URLs for direct external discovery and citation.
---

# Articles

AsiBackbone Learning articles are standalone technical arguments written for direct discovery, sharing, and citation. A reader can arrive from a search engine, newsletter, social link, conference resource list, or external reference without completing the Learning curriculum first.

## Start by Topic

| If you are interested in... | Start with |
| --- | --- |
| Developers who direct AI coding agents instead of writing most of the code, an agent-directed sprint from backlog to deployment, agile versus Scrum, whether a developer becomes a Scrum Master for agents, which decisions stay with people, review as the bottleneck, tests that share a gap in the specification, three adoption scenarios through 2029, and how junior developers learn when agents take the small tasks | [From Writing Code to Directing AI Agent Sprints: What Stays the Developer's Job?](2027/from-writing-code-to-directing-ai-agent-sprints.md) |
| An archive view that lifts EF Core query filters and shows another tenant's deleted rows, soft deletion versus tenant scope versus authorization, `IgnoreQueryFilters` with and without EF Core 10 filter names, a second `HasQueryFilter` that replaces the first, the older-version bypass that restores the tenant predicate, a tenant value captured in the cached model, required navigations that hide a missing filter, what `FromSql`, `FindAsync`, `ExecuteUpdateAsync`, and `SaveChangesAsync` do with filters, and testing with two tenants | [Your EF Core Query Filter Hides Deleted Rows. Does It Still Isolate Tenants?](2026/ef-core-query-filters-soft-delete-tenant-isolation.md) |
| A client that gives up while the downstream call keeps running, `HttpContext.RequestAborted`, disconnects versus request timeouts versus dependency budgets versus host shutdown, passing a request's token to the work it owns, linked cancellation tokens, `Task.WaitAsync` canceling a wait and not the task, one read shared by several callers, whether rate-limiter queue time counts against a request timeout, and why a timed-out write has an unknown outcome | [Your ASP.NET Core Request Timed Out. Did the Work Stop?](2026/aspnet-core-request-timeout-does-not-stop-work.md) |
| A repository test that passes on the EF Core InMemory provider although the row it saves breaks a foreign key, EF Core InMemory versus SQLite in memory, `Data Source=:memory:` connection lifetime, one database per test, asserting through a fresh context, a `HasMaxLength` limit that SQLite ignores and PostgreSQL enforces, and choosing a unit double, a relational database, or the deployed provider from the rule being tested | [Your EF Core InMemory Test Passed. What Did It Prove?](2026/ef-core-inmemory-test-what-it-proves.md) |
| Checking one bounded mathematical argument written by someone else, the difference between a proof draft, passing finite checks, and independent review, open review scopes for Hilbert-space unfolding (RCDS-005), joint linear observations and common kernels (RCDS-006), and fixed points of the product endofunctor on sets (RCDS-003), naming the exact commit reviewed, and reporting supported, corrected, unresolved, or refuted outcomes with their limits | [Can You Independently Check a Mathematical Claim? An Open Call for RCDS Review](2026/rcds-independent-mathematical-review.md) |
| An order and its lines saved with stock changes, whether to add `BeginTransactionAsync`, the transaction one `SaveChangesAsync` provides by default on a relational provider, partial state from two saves, lost updates that atomic saves do not prevent, set-based `ExecuteUpdateAsync` writes that cannot join a save, the smallest explicit transaction owned by one operation, reading committed state through a fresh context, context versus request versus transaction versus workflow lifetime, retrying execution strategies, and why a rollback cannot undo a remote call | [Do You Need an Explicit EF Core Transaction for This Save?](2026/when-explicit-ef-core-transaction-needed.md) |
| A request object dumped into a log to debug one rejected request, credentials, personal data, and unbounded payloads in logs, interpolated text versus structured properties, a serialized request in one property, an allowlist chosen from the diagnostic question, logging categories and counts instead of client text, `[LoggerMessage]` event identity, a narrow log scope, querying by properties, identifiers that are still sensitive, one owner for the exception, levels, cardinality, redaction as a backstop, and `FakeLogger` tests with a planted secret | [Stop Logging Entire Request Objects to Debug One Failure](2026/stop-logging-entire-request-objects.md) |
| An application that deploys and passes its health check but fails on the first request to a feature whose setting is missing, which configuration provider supplied the value that won, typed options with explicit enablement, conditional validation, `ValidateOnStart`, binding failures versus validation failures, settings that may safely default, reloads after startup, and validation messages that name the setting without its value, with tests that keep planted secrets out of the startup exception and captured logs | [Catch Broken ASP.NET Core Configuration Before the First Request](2026/validate-aspnet-core-configuration-before-first-request.md) |
| An API that returns either a bare `500` or a stack trace, keeping exception messages and internal details out of error responses, a stable Problem Details contract with its own `type`, expected outcomes returned as results instead of thrown, one `IExceptionHandler` that logs once, a public trace ID that correlates with the log event, malformed requests that throw only in `Development`, status-code pages for errors without exceptions, `Development` behavior, cancellation, and responses that have already started | [Return Useful API Errors Without Leaking Exception Details](2026/useful-api-errors-without-exception-details.md) |
| Approving MCP tools once and calling them later, tool descriptions and input schemas that change after review, `notifications/tools/list_changed`, definition fingerprints and canonicalization, call-time reapproval, host-owned argument contracts, untrusted tool output, and decision records without secrets | [You Approved an MCP Tool Yesterday. What Changed Before It Ran?](2026/mcp-tool-definition-changed-after-approval.md) |
| Picking up a newer `dotnet new` template release in a customized application, what `--force` overwrites and leaves behind, changed template defaults, clean old and new scaffolds, `.gitattributes` and CRLF patch failures, merge versus cherry-pick versus patch, lock-file regeneration, and EF Core migrations during a refresh | [How to Update a Scaffolded .NET Application Without Overwriting Your Code](2026/updating-a-dotnet-template-without-overwriting-customizations.md) |
| Declaring a security advisory remediated after a runtime or SDK update, previously generated or scaffolded source, app-local NuGet packages, self-contained deployments, reading an advisory by affected component, and remediation evidence | [Updating .NET Did Not Fix the Code Your Template Generated](2026/updating-dotnet-does-not-fix-generated-code.md) |
| Moving `UseExceptionHandler`, `UseAuthentication`, or `UseAuthorization` and an endpoint changing behavior, request and response order, short-circuiting middleware, exceptions that escape the handler, the middleware `WebApplication` adds automatically, and testing pipeline order | [Why Moving ASP.NET Core Middleware Breaks Your Endpoint](2026/moving-aspnet-core-middleware-breaks-endpoint.md) |
| `new HttpClient()` in every request, port exhaustion, a static client that misses DNS changes, `PooledConnectionLifetime`, `IHttpClientFactory`, named and typed clients, per-request headers, and cookies under pooled handlers | [Stop Creating an HttpClient for Every Request](2026/stop-creating-httpclient-for-every-request.md) |
| Choosing `AddTransient`, `AddScoped`, or `AddSingleton`, captive dependencies, a singleton holding a `DbContext`, scope validation, scopes in a `BackgroundService`, disposal, and `IDbContextFactory` | [Your Dependency Injection Lifetime Is an Ownership Decision](2026/dependency-injection-lifetime-is-ownership-decision.md) |
| Fire-and-forget `Task.Run` in an endpoint, `BackgroundService` and bounded channels, request-scoped services in background work, shutdown and restart losses, and what `202 Accepted` promises | [Task.Run Does Not Make ASP.NET Core Work Durable](2026/task-run-does-not-make-aspnet-core-work-durable.md) |
| Canceling a queued or running job, a cancellation that races the worker claiming it, stopping work already underway, and what to record when cancellation is too late | [Canceling a Queued Job Can Race With Execution](2026/revoke-job-after-it-enters-queue.md) |
| A payment provider call that timed out, whether the customer was charged, idempotency keys after a lost response, and resending versus reconciling | [A Payment API Timeout Leaves the Outcome Unknown](2026/payment-api-timeout-unknown-outcome.md) |
| One-time grants or capabilities accepted twice across application instances or after a restart, and what a shared, durable, atomic consumption store must guarantee | [An In-Memory Grant Store Is Not Distributed Replay Protection](2026/in-memory-grant-store-is-not-distributed-replay-protection.md) |
| Reconstructing what happened across an API, queue, worker, and webhook, correlation IDs versus trace IDs, duplicate and out-of-order delivery, and sampled traces as evidence | [A Correlation ID Is Not a Distributed Audit Trail](2026/correlation-id-is-not-distributed-audit-trail.md) |
| Authenticated requests whose account IDs, tenant values, prices, or status fields are still untrustworthy, over-posting, and object-level authorization | [Passing Authentication Does Not Make Input Trustworthy](2026/authentication-does-not-make-input-trustworthy.md) |
| Approvals and authorization checks that go stale before delayed execution, time-of-check to time-of-use, and which changes should invalidate a decision | [Your Security Check Passed. Then the World Changed.](2026/security-check-passed-then-world-changed.md) |
| What identity and authority should cross from an ASP.NET Core request to a queued job or `BackgroundService` | [A Background Job Should Not Inherit Everything the User Could Do](2026/background-job-should-not-inherit-user-authority.md) |
| Choosing which layer of a .NET application should authenticate, decide, and enforce, and covering every entry path to a side effect | [Where Should Authorization Live in a .NET Application?](2026/where-authorization-should-live-dotnet-application.md) |
| AI coding agents that find adjacent work outside their assigned issue | [Discovery Is Not Authorization: Using GitHub Issues to Govern AI-Assisted Development](2026/discovery-is-not-authorization-ai-assisted-development.md) |
| Polly, queue, and background-job retries that reuse an earlier authorization decision | [Your Retry Logic May Be Replaying an Authorization Decision](2026/retry-logic-may-replay-authorization-decision.md) |
| .NET LTS migrations, template-derived applications, upstream baselines, and isolated upgrade candidates | [You Don't Need to Roll Back What You Never Merged](2026/you-dont-need-to-roll-back-what-you-never-merged.md) |
| Allowed or approved operations that failed, unknown outcomes, retries, and compensation | [An Allowed Decision Does Not Mean the Operation Succeeded](2026/allowed-decision-does-not-mean-execution-succeeded.md) |
| Idempotency keys, duplicate delivery, capability replay, and ambiguous retries | [Idempotency Does Not Prevent Authority Replay](2026/idempotency-does-not-prevent-authority-replay.md) |
| Authorization outages, fail-open versus fail-closed, deferral, and degraded mode | [Should Authorization Fail Open, Fail Closed, or Defer?](2026/fail-open-fail-closed-or-defer.md) |
| Shared background workers, tenant isolation, and workload identity | [Can One Worker Safely Execute Delayed Operations for Many Tenants?](2026/multi-tenant-worker-execution-authority.md) |
| Workflow engines, approval state, retries, and who owns the execution decision | [When Should a Workflow Engine Own the Decision?](2026/when-workflow-engine-should-own-decision.md) |
| Delegated authority for background workers, queues, and delayed execution | [How Short-Lived Execution Authority Differs from User Authorization](2026/short-lived-execution-authority-vs-user-authorization.md) |
| Microsoft.AgentGovernance and host application architecture | [How Application Architecture Complements Microsoft.AgentGovernance](2026/application-architecture-complements-microsoft-agent-governance.md) |
| Policy-as-code, policy engines, and remote policy services in ASP.NET Core | [Policy as Code in ASP.NET Core Without Overengineering](2026/policy-as-code-aspnet-core-without-overengineering.md) |
| Authorization, approval, acknowledgment, and delayed execution | [Authorization vs. Approval vs. Acknowledgment: Which Decision Do You Actually Have?](2026/authorization-vs-approval-vs-acknowledgment.md) |
| Validating AI tool calls before execution | [What Should an AI Tool Gateway Validate Before Execution?](2026/validate-ai-tool-call-before-execution.md) |
| MediatR pipeline behaviors, decorators, and authorization boundaries | [Your Pipeline Behavior Can Watch the Operation. It Should Not Decide It.](2026/pipeline-behavior-should-not-decide-the-operation.md) |
| AI-assisted development and maintainer authority | [A Passing Agent Diff Is Not Project Authority](2026/a-passing-agent-diff-is-not-project-authority.md) |
| Audit evidence and decision provenance | [Your Audit Log Records the Story, Not the Decision](2026/your-audit-log-is-not-evidence.md) |
| Capability tokens, roles, and claims | [Do You Need a Capability Token, or Are Roles and Claims Enough?](2026/roles-claims-or-capability-token-dotnet.md) |
| AI tool execution and host authority | [Why an AI Tool Call Is a Proposal, Not Authority](2026/why-ai-tool-call-is-only-a-proposal.md) |
| ASP.NET Core authorization versus governed execution | [When ASP.NET Core Authorization Is Not Enough](2026/when-aspnet-core-authorization-is-not-enough.md) |
| Testing protected execution boundaries | [How to Test That a Denied Operation Never Executes](2026/test-denied-operation-never-executes.md) |
| NuGet package trust and software supply chain evidence | [A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy](2026/ci-badge-does-not-prove-package-integrity.md) |
| Authorization timing and resource-state decisions | [Your Authorization Check Runs Too Late](2026/authorization-check-runs-too-late.md) |

Prefer new articles as they are published? [Subscribe to the existing Learning RSS feed](https://asibackbone.github.io/Learning/feed.xml).

## Publication Model

Articles are not curriculum stages and do not require prior Learning material.

Each published article keeps a stable year-and-slug address:

```text
https://asibackbone.github.io/Learning/articles/<year>/<slug>.html
```

Once released, that URL is treated as permanent. Reorganizing tutorials, architecture pages, security material, or other curriculum content does not move an article.

The Learning site is the canonical publication host. Cross-posted copies should point back to the Learning article when the external platform supports canonical attribution.

## 2027 Archive

### [From Writing Code to Directing AI Agent Sprints: What Stays the Developer's Job?](2027/from-writing-code-to-directing-ai-agent-sprints.md)

**Christopher D. Cavell** · **January 1, 2027**

Three AI agents deliver an endpoint, a screen change, and tests by lunchtime, and every check is green, yet one member can cancel another member's reservation. This beginner-to-intermediate article uses that small feature to examine a plausible near-term shift: writing code may stop being a developer's primary responsibility, while defining intent, setting boundaries, verifying results, and answering for what ships become more of the job. It walks through an agent-directed sprint with a named person at each decision, separates agile, Scrum, and the Scrum Master, Product Owner, developer, and engineering lead responsibilities, and summarizes dated research with its limits. It then covers safeguards, failure modes, three scenarios through 2029 with prerequisites and counterexamples, and how junior developers can still learn. Claims are labeled as observed, forecast, or speculation, and a short tested C# example shows two proposals that pass the same four tests, only one of which checks ownership.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2027/from-writing-code-to-directing-ai-agent-sprints.html`

## 2026 Archive

### [Your EF Core Query Filter Hides Deleted Rows. Does It Still Isolate Tenants?](2026/ef-core-query-filters-soft-delete-tenant-isolation.md)

**Christopher D. Cavell** · **December 30, 2026**

An archive view needs deleted documents, so a developer lifts the EF Core query filters, and another tenant's documents appear with them. A test with one tenant passes anyway. This intermediate article separates three questions that the filters blur: what is visible by default, whose row it is, and whether the caller may use the operation. It lifts one named filter and keeps the other on EF Core 10, shows the contained bypass for older versions, and takes the tenant from trusted context that fails closed. It then maps which access paths the filters reach, shows a join that hides a missing filter, and protects writes separately. The tests use two tenants on SQLite, and seven deliberate mistakes confirm that they notice.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/ef-core-query-filters-soft-delete-tenant-isolation.html`

### [Your ASP.NET Core Request Timed Out. Did the Work Stop?](2026/aspnet-core-request-timeout-does-not-stop-work.md)

**Christopher D. Cavell** · **December 28, 2026**

A client gives up on a slow stock lookup and the API notices, but the warehouse keeps working because nobody passed the cancellation on. This intermediate article separates four events that look like one: a caller stops waiting, cancellation is signaled, the running code observes it, and the outcome becomes known. It repairs a lookup owned by one request with that request's token and a separate dependency budget, then shares one lookup between callers so that each can cancel its own wait without canceling the read. It also shows how middleware placement decides whether queue time counts against a deadline, and closes with a table that matches kinds of work to owners, tokens, and evidence. The tests use real connections to Kestrel wherever a client disconnect is claimed.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/aspnet-core-request-timeout-does-not-stop-work.html`

### [Your EF Core InMemory Test Passed. What Did It Prove?](2026/ef-core-inmemory-test-what-it-proves.md)

**Christopher D. Cavell** · **December 24, 2026**

A repository test saves a registration, reads it back, and passes on the EF Core InMemory provider, although the workshop it refers to does not exist. This intermediate article runs the same steps on SQLite in memory, where the foreign key rejects the write, and shows how to keep that database alive on an open connection, give each test its own copy, and assert through a fresh context. It then shows the same mistake one level up: SQLite stores a badge name longer than the configured limit, and a real PostgreSQL server refuses it. A table maps application rules, relational rules, and provider-specific behavior to the environment that can test them, and another states what each passing test proves and what it leaves untested.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/ef-core-inmemory-test-what-it-proves.html`

### [Can You Independently Check a Mathematical Claim? An Open Call for RCDS Review](2026/rcds-independent-mathematical-review.md)

**Christopher D. Cavell** · **December 16, 2026**

A proof draft can be internally consistent and a computational example can pass every test, yet neither says whether someone who did not produce the argument has checked it. This community review request explains that distinction and invites volunteers to independently review one bounded scope of three investigations in the external RCDS research repository: an even and odd coordinate unfolding of real square-summable sequences (RCDS-005), whether a finite subfamily of linear observations preserves the common kernel of a whole family (RCDS-006), and fixed points, initial algebras, and terminal coalgebras of the product endofunctor on sets (RCDS-003). Each investigation is divided into four scopes, so a reviewer can check only the mathematics or record discipline they are qualified to assess. The request names a fixed review commit, supplies a report template that records independence, method, outcome per obligation, and parts not examined, and explains how to run the finite C# laboratory locally without treating its output as proof. Learning hosts the request as a community invitation; it does not endorse, certify, or validate RCDS.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/rcds-independent-mathematical-review.html`

### [Do You Need an Explicit EF Core Transaction for This Save?](2026/when-explicit-ef-core-transaction-needed.md)

**Christopher D. Cavell** · **December 16, 2026**

An order is saved with its lines while stock is taken from the shelf count, and the developer is unsure whether to add `BeginTransactionAsync`. This intermediate article starts from the invariant the writes must keep, shows that, by default, one `SaveChangesAsync` is already atomic on a relational provider, and demonstrates with a database `CHECK` constraint that two saves can commit an order without its stock. It shows that an atomic save can still lose a concurrent update, moves the stock change to a set-based `ExecuteUpdateAsync` that cannot join a save, and joins the two writes with the smallest explicit transaction, owned by one operation and run inside the execution strategy so it still works and is replayed as a whole when retries are enabled. Twenty-six SQLite test cases read committed state through a fresh context, and the article separates context, request, transaction, and workflow lifetimes, explains why a rollback cannot undo a call that has already left the process, and ends with a decision table.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/when-explicit-ef-core-transaction-needed.html`

### [Stop Logging Entire Request Objects to Debug One Failure](2026/stop-logging-entire-request-objects.md)

**Christopher D. Cavell** · **December 13, 2026**

Support asks why one account's exports keep being rejected, and the quickest answer is a log line that dumps the whole request. This beginner-to-intermediate article shows what that line collects: a delivery token, an email address, free-text notes, and hundreds of column names, with the event's contents decided by the request type rather than by anyone who reviewed them. It shows that serializing the request into a named property makes the event look structured without making it safe, then starts from the diagnostic question and keeps only the properties that answer it: a rejection reason, a known format or `unsupported`, a range length, and a column count, declared once with `[LoggerMessage]` and a stable template and event ID, with the account and a server-generated request ID in a narrow scope. It shows how a consumer queries the event by its properties, why identifiers and exception messages can still carry sensitive data, why the handler that owns an exception logs it once, and why redaction is a backstop. Nineteen `FakeLogger` test cases plant a synthetic credential, show it is absent from every captured record on the paths exercised, keep two deliberately unsafe versions to show the search can fail, and state what a sentinel test cannot prove.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/stop-logging-entire-request-objects.html`

### [Catch Broken ASP.NET Core Configuration Before the First Request](2026/validate-aspnet-core-configuration-before-first-request.md)

**Christopher D. Cavell** · **December 5, 2026**

An orders API deploys, starts, and passes its health check, then fails hours later on the first request to an optional partner export whose endpoint never reached production. This beginner-to-intermediate article traces one setting through `appsettings.json`, `appsettings.Production.json`, and an environment variable that overrides both, and shows how to find which provider supplied the winning value without printing it. It binds the export to typed options with an explicit `Enabled` switch, requires the endpoint and API key only when the export is enabled, and adds `ValidateOnStart` so an unusable endpoint stops the host before it serves a request, with messages that name the setting but never its value. It separates binding failures, whose messages repeat the raw value, from validation failures, lets a cosmetic setting default, and states what startup validation does not prove: that the partner is reachable or trustworthy, or that a later reload is valid. Nineteen test cases on isolated configuration plant synthetic secrets and pin each case, including a disabled export that still fails to bind and an invalid reload that fails the first request after a successful start.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/validate-aspnet-core-configuration-before-first-request.html`

### [Return Useful API Errors Without Leaking Exception Details](2026/useful-api-errors-without-exception-details.md)

**Christopher D. Cavell** · **December 3, 2026**

A shipment API's ledger fails with an exception whose message holds a connection string, and the API either returns a bare `500` that no one can trace or a Problem Details document with the exception, the stack trace, and the password inside it. This beginner-to-intermediate article separates the two audiences of an error. Expected outcomes such as "not found" are returned as results with their own stable `type`; everything unexpected crosses one `IExceptionHandler` that builds a generic Problem Details response from constants, logs the exception once, and returns a trace ID that helps support correlate the response with that event, narrowing the search by event ID, time, and route. It explains why ASP.NET Core 10 logs a handled failure once where versions 8 and 9 logged it twice, what a trace ID can and cannot identify, why the same malformed request is answered directly in production but thrown into the handler in `Development`, and how to keep it at `400`. It gives error statuses that never involve an exception their own path through status-code pages, and covers the developer exception page, cancellation as a separate policy, and why a streaming response that has started cannot be replaced. Fifteen integration tests plant a synthetic secret and pin the status, media type, stable members, trace-ID correlation, and the secret's absence separately.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/useful-api-errors-without-exception-details.html`

### [You Approved an MCP Tool Yesterday. What Changed Before It Ran?](2026/mcp-tool-definition-changed-after-approval.md)

**Christopher D. Cavell** · **November 30, 2026**

A support assistant's reviewer approves an MCP tool that looks up invoices, and the next day the billing server's new release changes the tool's description and input schema to ask for payment details, while the host still trusts Monday's approval. This intermediate article treats MCP tool metadata as untrusted, mutable input. It inventories what a host relies on from server connection to response, explains what a definition fingerprint can and cannot prove and how it compares with canonicalization, pinning, authenticated transport, and supply-chain attestations, and separates approving a catalog from authorizing each call and from handling each response. A policy table says which changes should fail closed and which a policy may allow. A small, tested example rejects a call when the definition the model saw or the current definition has drifted from the approval, still enforces the host's own argument contract and the principal's permission when the fingerprint matches, and returns tool output as untrusted data. The article sketches a decision record with secret-minimization rules, covers the costs of the approach for mutable remote services and dynamic schemas, and describes Microsoft's Agent Governance Toolkit MCP extension as one current, optional reference.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/mcp-tool-definition-changed-after-approval.html`

### [How to Update a Scaffolded .NET Application Without Overwriting Your Code](2026/updating-a-dotnet-template-without-overwriting-customizations.md)

**Christopher D. Cavell** · **November 27, 2026**

A team reruns a newer template over its customized application with `dotnet new --force`, the build stays green, and an endpoint, a configuration section, and OpenAPI support silently disappear while a file the template no longer generates stays behind. This intermediate companion to the LTS migration article covers the file-level mechanics of a template refresh: recording exactly how the application was generated, regenerating the old and new template versions separately with identical explicit options, checking option defaults and determinism, and reviewing the clean upstream delta as added, changed, and deleted files. It shows why a patch can pass `git apply --check` and still fail `git apply --index` under `.gitattributes` line-ending normalization, demonstrates staging by mirroring into a disposable worktree as one solution, compares merge, cherry-pick, patch, and manual reconciliation, and explains lock-file regeneration, EF Core migration cautions, separate baseline and integration validation, and when the procedure costs more than it returns. Every outcome was observed with a small fictional template on .NET SDK 10.0.404.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/updating-a-dotnet-template-without-overwriting-customizations.html`

### [Updating .NET Did Not Fix the Code Your Template Generated](2026/updating-dotnet-does-not-fix-generated-code.md)

**Christopher D. Cavell** · **November 24, 2026**

A team updates its ASP.NET Core runtime on patch day, every version check and package scan passes, and the change is closed as remediated, while account-recovery pages scaffolded two years earlier remain exactly as they were generated. This intermediate article explains the ownership boundary: a runtime or SDK update repairs what ships in that runtime or SDK, but not app-local NuGet packages in an already published application, the runtime inside a self-contained deployment, or source that a template or scaffolder generated into the application. It shows how to inventory what an application actually owns and how to read an advisory by affected component rather than by one version number, using three advisories from Microsoft's November 2026 release cycle as a case study: a runtime fix with a standalone package exception (CVE-2026-114146), a standalone package fixed outside the runtime release (CVE-2026-118747), and scaffolding templates whose previously generated code needs a manual repair (CVE-2026-118741, with the CVE-2026-70175 follow-up). A component, owner, remediation, and evidence table says when patching alone is enough. A small, fictional generated handler is repaired with a focused change and three tests, two of which fail against the generated version. The article explains why NuGet auditing, lock files, SBOMs, and image scanners may not see a defect in first-party generated source, when a clean template baseline helps and why a focused fix is usually safer than regenerating, and why verified remediation is a scoped claim rather than a promise that an application is secure.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/updating-dotnet-does-not-fix-generated-code.html`

### [Why Moving ASP.NET Core Middleware Breaks Your Endpoint](2026/moving-aspnet-core-middleware-breaks-endpoint.md)

**Christopher D. Cavell** · **November 22, 2026**

An order API returned problem details for unhandled exceptions until a developer moved `UseExceptionHandler()` one line down during a cleanup. A failing endpoint still produced the same response, so the change looked safe, but when the store-lookup middleware timed out, its exception escaped the handler, clients received a `500` with no body, and the request log recorded no outcome. This beginner-to-intermediate guide uses two tiny tracing middleware components to show how a component that calls `next` wraps everything registered after it, why responses unwind in reverse order, and what a short-circuit removes from the trace, including a request log that loses every request a gate answers once the gate moves above it; breaks and repairs the exception handler's placement and explains what problem details depend on; separates the responsibilities of routing, authentication, and authorization and shows a valid user rejected with `401` when authorization runs first, and the exception that follows on .NET 10 when it runs before routing; explains the middleware `WebApplication` adds automatically, including how it supplies an omitted `UseAuthentication` call, why automatic authorization runs before your own request log, why calling `UseRouting` alone leaves automatic authorization ahead of routing on .NET 10 (a behavior ASP.NET Core 11 changes), and how the developer exception page can hide an escaping exception in `Development`; pins the behavior with sixteen in-process integration tests that run in `Production`, use deterministic test authentication, and assert exact event sequences rather than timing; and closes with four questions to ask before moving a registration.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/moving-aspnet-core-middleware-breaks-endpoint.html`

### [Stop Creating an HttpClient for Every Request](2026/stop-creating-httpclient-for-every-request.md)

**Christopher D. Cavell** · **November 20, 2026**

A storefront created and disposed an `HttpClient` in every product-page request, and during a sale its hosts ran out of local ports while the inventory API it called was healthy. The replacement, one static client, stopped the port exhaustion but kept sending traffic to a drained inventory cluster for half an hour after a deployment, and occasionally sent one shopper's store identifier with another shopper's request. This guide separates the lifetimes of a client, its handler, its pooled connections, the DNS answers behind them, and a single request; explains why a per-request client throws away a connection pool and why one static client with default settings never retires a busy connection; presents both supported strategies, a long-lived client with an intentional `PooledConnectionLifetime` and short-lived clients from `IHttpClientFactory`, and when each is proportionate; introduces named and typed clients without a class for every call, and shows how a hosted service uses a factory client per unit of work instead of capturing one; puts request-specific headers on the request rather than on shared defaults; keeps timeouts, caller cancellation, resilience, and authorization as separate decisions; explains why pooled handlers share and lose cookies; says when one dependency needs more than one client; and tests request construction, cancellation, the real registration, and the endpoint's failure mapping through a fake handler without asserting anything about connections or timing.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/stop-creating-httpclient-for-every-request.html`

### [Your Dependency Injection Lifetime Is an Ownership Decision](2026/dependency-injection-lifetime-is-ownership-decision.md)

**Christopher D. Cavell** · **November 19, 2026**

An online store cached exchange rates in a singleton that received the request-scoped EF Core `DbContext`, and for most of a day its two instances showed the same cart at different prices, while some requests failed with an EF Core concurrency error that nobody could reproduce. Scope validation would have refused the registration, but the team's environment was not named `Development`. This guide describes transient, scoped, and singleton by who shares an instance, how long it and everything it holds stay alive, whether concurrent requests reach it, and who disposes it; separates an instance's lifetime from the lifetime of the data it holds; shows what scope validation catches and what it cannot see; rejects two opposite repairs, making everything scoped and promoting services to singleton to save allocations; gives one small application a stateless mapper, a request-scoped service and `DbContext`, a thread-safe singleton cache built on immutable snapshots, and a `BackgroundService` that creates and disposes a scope for each refresh without becoming a service locator; explains request and explicit scopes, disposal ownership, and when `IDbContextFactory<TContext>` is the right tool; tests the real registrations with validation on and checks only the instance identities the design depends on; offers a six-question decision guide with a reasonable case for each lifetime; and states what a lifetime does not provide: durability, authorization, caching semantics, or coordination between instances.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/dependency-injection-lifetime-is-ownership-decision.html`

### [Task.Run Does Not Make ASP.NET Core Work Durable](2026/task-run-does-not-make-aspnet-core-work-durable.md)

**Christopher D. Cavell** · **November 17, 2026**

An accounting application made a slow month-end statement endpoint responsive by starting the work with `Task.Run`, discarding the task, and returning `202 Accepted`. A routine deployment then ended fourteen statements without an error or a log line, and a later change made statements fail with an unlogged `ObjectDisposedException` because the detached work used the request's `DbContext`. This guide separates detached work, host-managed execution, and durable acceptance; explains why detached work must resolve its services in a scope created for each work item; builds a bounded in-memory queue processed by a `BackgroundService` that refuses work when full, records each item's failure without letting cleanup errors hide it or stopping the host, closes admission when the worker is told to stop, and reports what it never started; states what that design guarantees, under which conditions, and what it may lose; gives deterministic tests for a full queue, a failed work item, work still pending when the host stops, and admission closing at shutdown, with every fake and helper in an appendix; explains what `202 Accepted` does and does not promise and why the response needs a stable identifier and a status resource; sketches storing the job before answering and when a separate worker or scheduler is justified; compares the options by completion, restart survival, latency, backpressure, and operational cost; and describes the simplest valid design for work that can safely be lost.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/task-run-does-not-make-aspnet-core-work-durable.html`

### [Canceling a Queued Job Can Race With Execution](2026/revoke-job-after-it-enters-queue.md)

**Christopher D. Cavell** · **November 14, 2026**

A support engineer canceled a queued contact export and was told it had been canceled, while a worker that had already read the job as queued overwrote the cancellation 21 milliseconds later and uploaded 48,112 contacts to a partner whose contract had ended. This guide separates broker delivery, the job's current state, the authority to start, and execution already underway; explains why re-reading the status, deleting the message, and disabling the button narrow the window without closing it; shows a conditional claim and a competing conditional cancellation on the same row, so at most one can move the job out of the queue and "canceled while queued" has a precise meaning; adds a second conditional write that authorizes delivery before the first effect that cannot be undone; treats cancellation after the claim as a request the worker honors only where stopping is safe; records every cancellation request, under a locked row and a client-supplied ID, with the state and attempt it found; states what recovery must not do; tests that hold one writer's transaction open while the other waits; and when one conditional update is the whole design. A companion [implementation reference](../aspnetcore/queued-job-cancellation-recovery-implementation-reference.md) carries the schema, single-statement claims, leases, recovery, the outbox and sweeper, the complete worker and cancellation methods, and a wider test matrix.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/revoke-job-after-it-enters-queue.html`

### [A Payment API Timeout Leaves the Outcome Unknown](2026/payment-api-timeout-unknown-outcome.md)

**Christopher D. Cavell** · **November 13, 2026**

A store's checkout call to a payment provider timed out, the provider charged the card 1.8 seconds later, and the store told the customer the payment had failed; the customer paid again under a fresh idempotency key and was charged twice, while the provider's notification for the first charge was discarded because nothing could match it to the order. This guide explains what a timeout does and does not tell you; why an unknown outcome is its own state, separate from failure; what to persist before the first send; the order of operations that sends each attempt at most once and survives double clicks; classifying responses by the provider's documented semantics; resolving an unknown attempt through notifications, lookups by your own reference, and settlement records, and why "not found" is not "not charged"; the conditions under which resending with the original idempotency key is safe; resilience handlers and SDKs that already retry; what fulfillment, inventory, cancellation, and support do meanwhile; tests for the unknown path; and when a simpler design is enough. A companion [implementation reference](../aspnetcore/payment-attempt-recovery-implementation-reference.md) carries the full schema, endpoint, notification handler, recovery loop, and test matrix.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/payment-api-timeout-unknown-outcome.html`

### [An In-Memory Grant Store Is Not Distributed Replay Protection](2026/in-memory-grant-store-is-not-distributed-replay-protection.md)

**Christopher D. Cavell** · **November 11, 2026**

A support application consumed one-time credit grants in a thread-safe `ConcurrentDictionary`, and a customer still received the same $250 credit twice: a retry after a gateway timeout reached a second instance whose memory had never seen the grant, and a rolling restart erased the record on the first. This guide shows why process-local atomicity does not extend across instances or restarts; why sticky sessions, a distributed cache, and short expiry narrow the gap without closing it; the minimum contract a production store must meet and the application features around it; one write that checks expiry and revocation, claims the grant, and records the operation; where admission belongs and how retries and recovery work; how replay protection differs from idempotency and exactly-once external effects; what to do when the store is unavailable; how long to retain consumption records; tests that model several instances and restarts; and when an in-memory store is the right choice.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/in-memory-grant-store-is-not-distributed-replay-protection.html`

### [A Correlation ID Is Not a Distributed Audit Trail](2026/correlation-id-is-not-distributed-audit-trail.md)

**Christopher D. Cavell** · **November 8, 2026**

One correlation ID connected every log line behind a disputed order cancellation, and the team still told the wrong story. Two shipments read as one retry, a rejected hold read as a transient conflict, and the partner's webhooks and a sampled-out trace never appeared in the search. This guide separates what a correlation ID supports from what readers conclude from it; gives decisions, intended effects, messages, attempts, and external events their own identities; shows what the API, worker, and webhook handler should record at each handoff; handles duplicate and out-of-order delivery without trusting cross-host timestamps; treats sampled traces as navigation rather than evidence; carries identifiers without payloads, credentials, or caller-controlled authority; and shows when structured logs plus durable operation records are enough.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/correlation-id-is-not-distributed-audit-trail.html`

### [Passing Authentication Does Not Make Input Trustworthy](2026/authentication-does-not-make-input-trustworthy.md)

**Christopher D. Cavell** · **November 7, 2026**

Every request behind five disputed orders on a wholesale ordering API carried a valid token: last month's prices from a cached mobile build, an account ID a buyer no longer had rights to, a tenant ID from a copied configuration file, a negative quantity, and a status of `Approved` added by a script. This guide separates what authentication establishes from what the rest of the request claims; sorts every value into identity, selectors, caller-owned input, server-owned facts, and hints; maps malformed, stale, unauthorized, cross-tenant, and adversarial input to the component that owns each; rebuilds the endpoint with a narrow DTO, a validator, one scoped query per resource, server-side pricing, and the client's total as a precondition; explains which token claims can decide access; and shows how little extra work most endpoints need.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/authentication-does-not-make-input-trustworthy.html`

### [Your Security Check Passed. Then the World Changed.](2026/security-check-passed-then-world-changed.md)

**Christopher D. Cavell** · **November 5, 2026**

A sales manager approves a quote that changes a minute before her click, and four days later the offer goes out under a lowered approval limit, after she has changed roles and the customer has been placed on credit hold, because a status flag says `Approved`. This guide separates the historical truth of a decision from current eligibility to act on it; classifies six kinds of change by whether they need a new decision, a re-read, a re-evaluation, a written policy choice, or no action; explains why invalidating on every change is its own failure; compares re-reading, version binding, event invalidation, expiry, and accepting facts as of the decision; closes the time-of-check to time-of-use gap with a reviewed-terms precondition at approval and a conditional EF Core claim at use; and states when ordinary authorization at the point of use is enough.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/security-check-passed-then-world-changed.html`

### [A Background Job Should Not Inherit Everything the User Could Do](2026/background-job-should-not-inherit-user-authority.md)

**Christopher D. Cavell** · **November 2, 2026**

A report job first forwards the analyst's access token, which expires in a backed-up queue, and then runs under a broad service identity, which produces a statement for an analyst removed from the account, includes bank details their screen masks, and records nobody but the service account. This guide separates requester identity, worker identity, the accepted operation, job delivery, and the check before work starts; explains why a queue message should carry a job identifier rather than tokens, claims, or credentials; follows one `Generate Report` flow from HTTP request to `BackgroundService`; classifies which changes should stop a waiting job; covers reusing authorization handlers in a worker, two-actor evidence, delegated access when a downstream service must see the user, and authorizing the finished report against its actual contents; and states when a stored job identifier plus current authorization is enough.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/background-job-should-not-inherit-user-authority.html`

### [Where Should Authorization Live in a .NET Application?](2026/where-authorization-should-live-dotnet-application.md)

**Christopher D. Cavell** · **October 28, 2026**

An invoice-approval feature gains a bulk screen, a chat approval bot, and a nightly auto-approval job, and a clerk ends up approving their own invoices because each entry path carried its own copy of the rules. This guide separates establishing the actor, establishing facts, deciding, and enforcing; compares what middleware, endpoint policies, resource-based checks, pipeline behaviors, application services, domain models, data-access filters, policy engines, and later executors can each see; puts the deciding check where every path to the side effect meets; keeps early checks from rejecting what the decision would allow; and states when an endpoint policy is the whole design.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/where-authorization-should-live-dotnet-application.html`

### [Discovery Is Not Authorization: Using GitHub Issues to Govern AI-Assisted Development](2026/discovery-is-not-authorization-ai-assisted-development.md)

**Christopher D. Cavell** · **October 26, 2026**

An AI coding agent assigned to add a CSV export finds a slow query, a possible cross-tenant read, a documentation mismatch, and a refactoring it would prefer, and fixing all four in one pull request lets unreviewed changes ride on an approved one. This guide treats the issue as a work order with an outcome, acceptance criteria, non-goals, and constraints; sorts discoveries into blocking dependencies, separate work, security-sensitive findings, and noise; shows when an agent should stop and ask, propose a linked follow-on issue, escalate privately, or drop a finding; describes what a follow-on issue should carry; explains what GitHub references, sub-issues, dependencies, and closing keywords do and do not guarantee; treats issue text from people without authority as data rather than instructions; and states when a lighter process is enough.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/discovery-is-not-authorization-ai-assisted-development.html`

### [Your Retry Logic May Be Replaying an Authorization Decision](2026/retry-logic-may-replay-authorization-decision.md)

**Christopher D. Cavell** · **October 25, 2026**

A background job that creates an external share fails during a provider outage, and its automatic retry succeeds hours later, after the project has been placed under legal hold. This guide explains why `HttpClient` resilience handlers, Polly pipelines, queue redelivery, and job-library retries decide when an attempt may run again but not whether the earlier authorization decision still applies. It covers how retry layers multiply, putting the eligibility check inside every loop that can outlive the decision, re-evaluating against authoritative state or enforcing explicit decision bounds when re-evaluation is not possible, resending only what is established as safe to repeat, reconciling ambiguous timeouts instead of resending them, keeping a service-credential refresh separate from re-authorization, tests that prove a retry cannot execute under stale authority, and when ordinary retry plus current authorization is enough.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/retry-logic-may-replay-authorization-decision.html`

### [You Don't Need to Roll Back What You Never Merged](2026/you-dont-need-to-roll-back-what-you-never-merged.md)

**Christopher D. Cavell** · **October 23, 2026**

A team derived its service from an upstream template, and the next .NET LTS generation changes the runtime, frameworks, dependencies, and generated structure at once. This guide explains how a preserved upstream baseline, a new baseline generated with the same inputs, and an isolated integration candidate let the team evaluate that generation without disturbing the supported line. It covers the three-way integration model and the Git mechanisms that can carry it out, qualifying the raw baseline before the integrated candidate, separating "runs on the new LTS" from "ready to adopt it," continuing fixes and security updates on `main`, objective adoption evidence, discarding a failed candidate without reverting anything, what the pattern does not solve, choosing a baseline mechanism, and ReferenceApplication as a bounded case study.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/you-dont-need-to-roll-back-what-you-never-merged.html`

### [An Allowed Decision Does Not Mean the Operation Succeeded](2026/allowed-decision-does-not-mean-execution-succeeded.md)

**Christopher D. Cavell** · **October 13, 2026**

A merchant-payout suspension is allowed, sent to the payment processor, and times out. This short guide follows that one operation from proposal through decision, authority, claim, attempt, observed outcome, and reconciliation to separate decision truth from execution truth; explains why the historical decision stays `Allowed` when execution fails; walks through failure before execution, deterministic rejection, a timeout after a possible effect, and a lost completion record; and covers retry versus a materially new attempt, compensation as its own governed operation, a decision/execution matrix, focused tests, and when a synchronous result and ordinary logs are enough.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/allowed-decision-does-not-mean-execution-succeeded.html`

### [Idempotency Does Not Prevent Authority Replay](2026/idempotency-does-not-prevent-authority-replay.md)

**Christopher D. Cavell** · **October 12, 2026**

A queued refund is delivered twice, and the payment provider times out after accepting the first request. This guide uses that one .NET scenario to separate authority replay, duplicate transport delivery, atomic capability consumption, operation identity and idempotency keys, and inbox/outbox deduplication; explains why reused authority must be rejected even when the operation underneath is idempotent, and why one-use authority does not justify retrying an ambiguously completed side effect; and shows how to record an unknown outcome, reconcile it, and decide when a later attempt is materially new, including when ordinary idempotency is the whole answer.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/idempotency-does-not-prevent-authority-replay.html`

### [Should Authorization Fail Open, Fail Closed, or Defer?](2026/fail-open-fail-closed-or-defer.md)

**Christopher D. Cavell** · **October 10, 2026**

When a remote policy service times out, the code that called it makes an authorization decision whether anyone designed one or not. This guide follows one ASP.NET Core export endpoint through a policy outage to separate an explicit denial from an unavailable decision, keep timeouts, retries, circuit breakers, and fallbacks from manufacturing authority, choose a per-operation outage treatment of rejection, bounded deferral, escalation, or tightly bounded local evaluation, stop and reconcile when an external side effect may already have happened, and test that nothing protected executes while authority is unavailable, including when a plain "unavailable, try again later" is the whole answer.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/fail-open-fail-closed-or-defer.html`

### [Can One Worker Safely Execute Delayed Operations for Many Tenants?](2026/multi-tenant-worker-execution-authority.md)

**Christopher D. Cavell** · **October 6, 2026**

Checking that a grant's tenant matches the resource's tenant stops one tenant's delayed operation from being turned into another's, but it does not contain a compromised shared worker that is authorized for every tenant. This guide follows one overnight customer-data export to separate substitution prevention, workload identity, and compromise isolation, shows how the protected host resolves and re-enforces the tenant, explains how to identify a workload unambiguously and handle ASP.NET Core claim mapping, and compares a shared worker with partitioned identities, per-tenant execution, and tenant-bound token exchange, including when the shared worker is the right choice.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/multi-tenant-worker-execution-authority.html`

### [When Should a Workflow Engine Own the Decision?](2026/when-workflow-engine-should-own-decision.md)

**Christopher D. Cavell** · **October 5, 2026**

A workflow engine can own sequencing, timers, retries, and approval tasks without owning the permission to perform a side effect now. This guide follows one production deployment to show why `Approved` is not current permission, how to evaluate independently owned policy at the protected execution boundary when work is delayed or retried, and when a workflow that shares one cohesive boundary with the executor can simply own the decision.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/when-workflow-engine-should-own-decision.html`

### [How Short-Lived Execution Authority Differs from User Authorization](2026/short-lived-execution-authority-vs-user-authorization.md)

**Christopher D. Cavell** · **October 3, 2026**

A user's authorization answers whether they may request an operation now; it is not the right authority to forward to a background worker. This guide follows one scheduled vendor payout to show how to delegate only one operation, resource, audience, time window, and use count to a later executor, what the protected host must still check at execution time, and when no extra grant is needed at all.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/short-lived-execution-authority-vs-user-authorization.html`

### [How Application Architecture Complements Microsoft.AgentGovernance](2026/application-architecture-complements-microsoft-agent-governance.md)

**Christopher D. Cavell** · **October 2, 2026**

Microsoft.AgentGovernance gives .NET teams deterministic runtime policy evaluation for agent actions. That verdict is strongest when the surrounding application still owns authoritative context, workflow state, protected execution, failure handling, and evidence. This guide follows one AI-proposed refund through a host-owned control flow and shows where the governance verdict belongs.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/application-architecture-complements-microsoft-agent-governance.html`

### [Policy as Code in ASP.NET Core Without Overengineering](2026/policy-as-code-aspnet-core-without-overengineering.md)

**Christopher D. Cavell** · **September 30, 2026**

Policy-as-code is a way to make decision logic explicit, reviewable, and testable, not a requirement to adopt a separate engine or remote service. This guide follows one ASP.NET Core refund endpoint to show when ordinary code or framework authorization is enough, and which real pressures justify an in-process policy component, an embedded engine, or a remote decision service.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/policy-as-code-aspnet-core-without-overengineering.html`

### [Authorization vs. Approval vs. Acknowledgment: Which Decision Do You Actually Have?](2026/authorization-vs-approval-vs-acknowledgment.md)

**Christopher D. Cavell** · **September 27, 2026**

Authorization, approval, and acknowledgment answer different questions, bind to different things, and expire on different clocks. This guide uses one sensitive-data export to show what each decision proves, what it does not, and why none of them should silently become permission to execute later.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/authorization-vs-approval-vs-acknowledgment.html`

### [What Should an AI Tool Gateway Validate Before Execution?](2026/validate-ai-tool-call-before-execution.md)

**Christopher D. Cavell** · **September 27, 2026**

Structured model output becomes eligible for execution only after the trusted host independently validates its shape, meaning, context, authority, and current permission. This is the ordered checklist, covering approvals, retries, and uncertain outcomes, with tests that prove proposals blocked before execution never reach the executor.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/validate-ai-tool-call-before-execution.html`

### [Your Pipeline Behavior Can Watch the Operation. It Should Not Decide It.](2026/pipeline-behavior-should-not-decide-the-operation.md)

**Christopher D. Cavell** · **September 26, 2026**

A generic, operation-agnostic pipeline behavior wraps a call that has already been chosen; it sees the request rather than the resource, cannot express operation-specific outcomes without an operation-specific contract, and can be bypassed by registration order or a second entry path.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/pipeline-behavior-should-not-decide-the-operation.html`


### [A Passing Agent Diff Is Not Project Authority](2026/a-passing-agent-diff-is-not-project-authority.md)

**Christopher D. Cavell** · **September 13, 2026**

A case study of AI-assisted development: two pull requests for an optional X publisher show why passing checks, production evidence, and maintainer authority answer different questions.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/a-passing-agent-diff-is-not-project-authority.html`

### [Your Audit Log Records the Story, Not the Decision](2026/your-audit-log-is-not-evidence.md)

**Christopher D. Cavell** · **September 7, 2026**

An audit line written after execution describes an outcome; evidence requires a recorded decision, a binding to the operation it authorized, and integrity that outlives the process that wrote it.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/your-audit-log-is-not-evidence.html`

### [Do You Need a Capability Token, or Are Roles and Claims Enough?](2026/roles-claims-or-capability-token-dotnet.md)

**Christopher D. Cavell** · **September 2, 2026**

Use roles or claims when current host authorization is enough; introduce a capability only when narrow authority must survive a later, delegated, or cross-boundary execution step.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/roles-claims-or-capability-token-dotnet.html`

### [Why an AI Tool Call Is a Proposal, Not Authority](2026/why-ai-tool-call-is-only-a-proposal.md)

**Christopher D. Cavell** · **August 28, 2026**

A model may propose a tool call, but valid JSON and a known tool do not create authority; the trusted host still owns context, authorization, credentials, and execution.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/why-ai-tool-call-is-only-a-proposal.html`

### [When ASP.NET Core Authorization Is Not Enough](2026/when-aspnet-core-authorization-is-not-enough.md)

**Christopher D. Cavell** · **August 26, 2026**

ASP.NET Core authorization is often the right answer; add a broader decision/execution lifecycle only when workflow, time, authority, or evidence crosses the request boundary.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/when-aspnet-core-authorization-is-not-enough.html`

### [How to Test That a Denied Operation Never Executes](2026/test-denied-operation-never-executes.md)

**Christopher D. Cavell** · **August 26, 2026**

A denied result is useful evidence, but a denied result plus zero protected executor calls proves the execution boundary held.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/test-denied-operation-never-executes.html`

### [A Green CI Badge Does Not Prove Your .NET Package Is Trustworthy](2026/ci-badge-does-not-prove-package-integrity.md)

**Christopher D. Cavell** · **August 23, 2026**

A practical guide to tracing a NuGet package from reviewed source through build, publication, and verifiable release evidence.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/ci-badge-does-not-prove-package-integrity.html`

### [Your Authorization Check Runs Too Late](2026/authorization-check-runs-too-late.md)

**Christopher D. Cavell** · **August 23, 2026**

Authorization can succeed while resource-state or workflow rules still block execution; resolve that decision before protected side effects begin.

Permanent URL: `https://asibackbone.github.io/Learning/articles/2026/authorization-check-runs-too-late.html`

## Articles and Tutorials Serve Different Jobs

| Tutorial | Article |
| --- | --- |
| Part of a learning progression | Standalone technical argument |
| May have prerequisites | No curriculum prerequisite |
| Teaches a concept systematically | Makes one useful argument completely |
| May move as the curriculum evolves | Keeps a permanent publication URL |

Articles may link to tutorials, samples, labs, ADRs, or implementation repositories for deeper study, but those materials are optional follow-up rather than prerequisites.

## Contribute an Article

Want to contribute an article? See the [article publishing guidance](https://github.com/AsiBackbone/Learning/blob/main/CONTRIBUTING.md#publishing-authored-articles).

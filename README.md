![Learning social image](https://raw.githubusercontent.com/AsiBackbone/Learning/main/docs/images/asibackbone-social.png)

# AsiBackbone Learning

[![Documentation Validation](https://github.com/AsiBackbone/Learning/actions/workflows/docs-validation.yml/badge.svg?branch=main)](https://github.com/AsiBackbone/Learning/actions/workflows/docs-validation.yml)
[![Samples Validation](https://github.com/AsiBackbone/Learning/actions/workflows/samples-validation.yml/badge.svg?branch=main)](https://github.com/AsiBackbone/Learning/actions/workflows/samples-validation.yml)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/14572/badge)](https://www.bestpractices.dev/projects/14572)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/AsiBackbone/Learning/badge)](https://scorecard.dev/viewer/?uri=github.com/AsiBackbone/Learning)
[![Docs](https://img.shields.io/badge/docs-GitHub%20Pages-blue)](https://asibackbone.github.io/Learning/)
[![Zenodo DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.21938556-blue)](https://doi.org/10.5281/zenodo.21938556)

**Practical .NET architecture education for governed execution, secure applications, AI integration, and policy-driven systems.**

`AsiBackbone/Learning` teaches how proposed operations can move through explicit policy decisions, acknowledgments, scoped authority, host-owned execution, and durable audit evidence.

**You can use this material without installing the `AsiBackbone` framework.** Tutorials, samples, comparisons, and labs are intended to remain useful as independent architecture education.

`AsiBackbone` is the product name. Learning is the educational layer of the AsiBackbone organization and keeps its architecture lessons useful independently of the product implementation.

## Five-Minute Preview — Watch Policy as Code Stop an Operation

Want the shortest look at this .NET architecture before deciding whether to read further? With .NET SDK 10.0.405 or a later 10.0.4xx patch installed (pinned in `global.json`), clone the repository and run one command:

```bash
git clone https://github.com/AsiBackbone/Learning.git
cd Learning
dotnet run --project samples/decision-before-execution/Sample/DecisionBeforeExecution.csproj
```

The console sample evaluates five deterministic `account.disable` requests. Look for one thing: only the `Allowed` request prints `Executor invoked: True`. The denied, deferred, escalation-recommended, and acknowledgment-required requests never reach the executor.

That single observation — **a blocked decision never reaches the executor** — is the boundary the rest of Learning explains, whether the operation sits behind ASP.NET Core authorization, runs in a background job, or is an AI tool call.

Tests, troubleshooting, and the deeper explanation are optional next steps in the ten-minute path below. If anything in this preview was unclear, ask in [Q&A](https://github.com/orgs/AsiBackbone/discussions/categories/q-a).

## Quick Start — Run It in 10 Minutes

Prefer to see the architecture run before reading the deeper explanation? The foundational **Decision Before Execution** sample provides the shortest path from clone to observable behavior.

**Prerequisite:** .NET SDK 10.0.405 or a later 10.0.4xx patch. `global.json` pins `10.0.405` with `rollForward: latestPatch`, establishing the .NET 10.0.16 servicing baseline; an earlier .NET 10 feature band such as 10.0.1xx will not resolve.

Learning selects `Microsoft.Testing.Platform` in `global.json`, and every sample test project uses the aligned `xunit.v3` runner integration. The same `dotnet test` commands are used locally and in CI.

From a terminal:

```bash
git clone https://github.com/AsiBackbone/Learning.git
cd Learning

dotnet run --project samples/decision-before-execution/Sample/DecisionBeforeExecution.csproj

dotnet test samples/decision-before-execution/Tests/DecisionBeforeExecution.Tests.csproj
```

#### Windows path-length troubleshooting

The repository is intended to clone and build normally on supported Windows environments.

If Git reports `Filename too long` during clone or checkout, you can enable Git for Windows long-path support:

```powershell
git config --global core.longpaths true
```

You can also reduce total path length by cloning the repository into a short location such as:

```text
C:\src\Learning
```


### What to Observe

The sample makes one architectural invariant visible:

> **A blocked decision never reaches the executor.**

```text
Allowed decision
   ↓
Host-owned executor invoked

Denied / deferred / escalation-recommended / acknowledgment-required decision
   ↓
Executor not invoked
```

The console sample evaluates five deterministic scenarios and verifies that exactly one allowed operation crosses the execution boundary. The focused xUnit tests make the same contract repeatable for local development and CI.

Want to understand why this boundary exists or experiment with it?

- [Decision Before Execution sample README](samples/decision-before-execution/README.md)
- [Decision Before Execution tutorial](docs/tutorials/decision-before-execution.md)
- [Getting Started](docs/getting-started/index.md)

## Choose Your Next Step

| If you want to... | Start here |
| --- | --- |
| Learn the foundational governed-execution boundary | [Decision Before Execution](docs/tutorials/decision-before-execution.md) |
| Route from a problem you already recognize | [Find Your Path](docs/getting-started/find-your-path.md) |
| See the curriculum and prerequisites at a glance | [Learning Path Map](docs/getting-started/learning-path-map.md) |
| Copy or prepare package syntax against Learning 1.9's reviewed AsiBackbone 7.0 baseline | [AsiBackbone 7.0 Compatibility and API Boundary](docs/getting-started/asibackbone-7-api-boundary.md) |
| Maintain the historical Learning 1.0 / AsiBackbone 6.0 contract or interpret 5.x material | [Learning 1.0 and AsiBackbone 6.0 Compatibility Guide](docs/getting-started/learning-1-asibackbone-6-compatibility.md) |
| Decide whether ASP.NET Core authorization is already enough | [When ASP.NET Core Authorization Is Enough](docs/architecture/when-aspnet-core-authorization-is-enough.md) |

## What This Architecture Looks Like in Practice

A governed system makes the proposed operation, relevant context, active constraint, decision, and execution boundary visible.

```text
Proposed operation:
account.disable

Context:
Account is protected

Constraint:
Protected accounts require escalation

Decision:
EscalationRecommended

Execution:
Not invoked
```

Learning explores the architectural boundaries that make behavior like this explicit, testable, auditable, and separable from execution. The same reasoning can be applied to administrative workflows, infrastructure changes, sensitive API operations, AI tool calls, and other consequential actions.

## Foundational Learning Path

The established five-part sequence moves from proposed intent to governed AI-assisted execution:

1. [Decision Before Execution](docs/tutorials/decision-before-execution.md)
2. [Policy Context and Explicit Decision Outcomes](docs/tutorials/policy-context-and-explicit-decision-outcomes.md)
3. [Decision Receipts and Acknowledgment](docs/tutorials/decision-receipts-and-acknowledgment.md)
4. [Scoped Capability and Host-Owned Execution](docs/tutorials/scoped-capability-and-host-owned-execution.md)
5. [Governed AI Tool Gateway](docs/tutorials/governed-ai-tool-gateway.md)

Each foundational topic is reinforced by runnable samples, focused architectural-invariant tests, and hands-on labs.

Want to understand why Learning uses a problem-first tutorial model, how tutorials differ from labs, or how canonical and alternative patterns are handled? See the [Learning Model](docs/getting-started/learning-model.md).

## AsiBackbone Ecosystem

The organization contains complementary projects with different responsibilities:

| Project | Primary role |
| --- | --- |
| [Learning](https://asibackbone.github.io/Learning/) | Teaches concepts, patterns, tradeoffs, samples, and labs |
| [AsiBackbone](https://github.com/AsiBackbone/AsiBackbone) | Working governance and policy-control implementation |
| [NetCoreApplicationTemplate](https://github.com/AsiBackbone/NetCoreApplicationTemplate) | Secure-by-default ASP.NET Core application template and architecture specimen |
| [ReferenceApplication](https://github.com/AsiBackbone/ReferenceApplication) | The stable integration example, not a product: an NCAT-generated host that adopts AsiBackbone governance (stable `1.x`) |

Learning connects to the implementation repositories when fuller examples are useful, but adoption of either implementation repository is not required to benefit from the educational material.

## Scope and Boundaries

AsiBackbone Learning is an educational and architectural resource.

- It teaches architectural patterns; it does not certify compliance or guarantee security.
- Examples do not replace application-specific security, legal, regulatory, safety, or operational review.
- Learning-owned sample types are framework-neutral teaching models, not `AsiBackbone.*` package API signatures.
- Learning is not an AI model, an artificial general intelligence or artificial superintelligence implementation, or a robotics controller.
- No `AsiBackbone` package is required, and no pattern is presented as universally correct.

Production systems remain responsible for their own authentication, authorization, persistence, infrastructure, threat modeling, safety controls, regulatory requirements, and operational execution.

## Project and Community

Use the canonical project surfaces for deeper information rather than treating the root README as the full reference manual:

**Exploratory feedback → [Organization Discussions](https://github.com/orgs/AsiBackbone/discussions) · Concrete work → [Issues](https://github.com/AsiBackbone/Learning/issues) · Changes → [Pull Requests](https://github.com/AsiBackbone/Learning/pulls)**

### Feedback That Helps Most Now

The Learning 1.9 foundational path is established, so the most useful feedback now comes from first-time readers: unclear prerequisites, confusing terminology, commands that failed, missing counterexamples, and cases where the pattern is unnecessary for your application.

Start a discussion in the category that fits, and name `AsiBackbone/Learning` in it:

| Category | Question to answer |
| --- | --- |
| [Q&A](https://github.com/orgs/AsiBackbone/discussions/categories/q-a) | What is unclear in the five-minute preview or the ten-minute quick start? |
| [Ideas](https://github.com/orgs/AsiBackbone/discussions/categories/ideas) | Which tutorial, lab, or counterexample should Learning add next? |
| [Architecture & Integration](https://github.com/orgs/AsiBackbone/discussions/categories/architecture-integration) | Where would this decision-before-execution or policy-as-code approach not fit your application? |

When feedback becomes concrete repository work — a reproducible bug, a content correction, or a scoped improvement — use the [issue forms](https://github.com/AsiBackbone/Learning/issues/new/choose) instead.

- **Published documentation:** [asibackbone.github.io/Learning](https://asibackbone.github.io/Learning/)
- **XML sitemap:** `https://asibackbone.github.io/Learning/sitemap.xml` — submit this canonical sitemap URL to Google Search Console and Bing Webmaster Tools.
- **Contribution guidance:** [CONTRIBUTING.md](CONTRIBUTING.md)
- **Project status and planned work:** [ROADMAP.md](ROADMAP.md)
- **Questions and ideas:** [Q&A](https://github.com/orgs/AsiBackbone/discussions/categories/q-a), [Ideas](https://github.com/orgs/AsiBackbone/discussions/categories/ideas), and [Architecture & Integration](https://github.com/orgs/AsiBackbone/discussions/categories/architecture-integration) in the AsiBackbone Organization Discussions
- **Governance:** [GOVERNANCE.md](GOVERNANCE.md)
- **Security policy:** [SECURITY.md](SECURITY.md)
- **Citation metadata:** [CITATION.cff](CITATION.cff)
- **Licensing details:** [LICENSING.md](LICENSING.md)
- **X publication operations:** [X_PUBLISHING.md](X_PUBLISHING.md)

### Search discovery and change notification

The XML sitemap is the complete canonical discovery inventory for the published Learning site. IndexNow complements that inventory with a narrower post-deployment signal: after GitHub Pages deploys successfully, the publication workflow notifies participating search engines only about canonical Learning URLs that were added, modified, or removed since the previously deployed revision. IndexNow does not replace the sitemap and does not determine whether documentation is publishable.

The site publishes `deployment-revision.txt` so the next publication can compare against the revision actually represented by GitHub Pages rather than assuming the immediately preceding commit was deployed. On the first run, the workflow falls back to the push base revision. The public `indexnow-key.txt` file verifies control of the `/Learning/` URL space through IndexNow `keyLocation`; it is intentionally public protocol verification material, not a private workflow credential. IndexNow service failures are reported as non-blocking warnings after deployment.

An optional, separate post-deployment publisher can announce newly eligible
`feed: true` documents on X. It consumes the same source frontmatter as RSS but
does not read or modify `feed.xml`. Durable receipts, canonical-URL
reconciliation, and a deployed-revision cursor provide retryable,
effectively-once delivery without making X availability a documentation
deployment dependency. See the [X Publication Runbook](X_PUBLISHING.md) for the
security boundary, setup, dry-run, retry, recovery, and disable procedures.

Issues are best used for concrete repository work; organization Discussions are better suited to exploratory architecture questions, tutorial proposals, alternatives, design debates, and community examples. Name `AsiBackbone/Learning` when the conversation is specific to this repository.

## Open proposals, bounded authority

> **Proposal is open. Authority is bounded.**

Anyone may submit a proposal through [AsiBackbone Organization Discussions](https://github.com/orgs/AsiBackbone/discussions), including one drafted with AI assistance; the person who posts it is responsible for it. In this community process, human maintainers alone decide whether a proposal becomes organizational work and authorize any downstream action. See the [public proposal intake guidance](https://github.com/AsiBackbone/.github/blob/main/CONTRIBUTING.md#public-proposal-intake).

## Project Status

**[Learning 1.11.0](https://github.com/AsiBackbone/Learning/releases/tag/v1.11.0) is the published archival release; the documentation site follows `main` and may include material added after that snapshot.** The [2026-12-06 implementation-currentness review](docs/getting-started/implementation-currentness-review-2026-12-06.md) deliberately retains AsiBackbone `v7.0.0` and NCAT `v2.11.2` as teaching baselines after reviewing releases `v7.5.7` and `v2.11.13`, with ReferenceApplication `v1.0.5` as current integration evidence. Those pins are not current production installation advice. Learning 1.0 / AsiBackbone 6.0 remains historical.

The foundational tutorial, sample, test, and lab path is established. See the [AsiBackbone 7.0 Compatibility and API Boundary](docs/getting-started/asibackbone-7-api-boundary.md) for the selected implementation references, the [2026-12-06 Implementation Currentness Review](docs/getting-started/implementation-currentness-review-2026-12-06.md) for the retain decision, the [Learning 1.12.0 Release Readiness record](docs/getting-started/learning-1-12-release-readiness.md) for the current release review, and [ROADMAP.md](ROADMAP.md) for the maintained direction.

## Citing a Release

Use the [Zenodo concept DOI](https://doi.org/10.5281/zenodo.21938556) when citing the evolving Learning work as a whole.

When reproducibility depends on the exact material reviewed, cite the version-specific DOI shown on that release's Zenodo record and include the corresponding Learning version or GitHub tag. [GitHub Releases](https://github.com/AsiBackbone/Learning/releases) provides the versioned repository trail.

Stable GitHub Releases also attach durable, anonymously downloadable release
notes, a scoped SPDX sample/dependency inventory, and a SHA-256 evidence
manifest. See the [Stable Release Evidence Runbook](RELEASE.md) for scope and
verification commands.

## License

AsiBackbone Learning uses component-specific licensing:

- Documentation, educational material, and diagrams: **CC BY 4.0**
- Executable sample code under `samples/`: **MIT License**
- Source-code snippets embedded in documentation: **MIT License** unless otherwise noted

See [LICENSING.md](LICENSING.md) for the complete licensing policy.

---

**AsiBackbone Learning is not intended to provide doctrine. It is intended to provide patterns worth examining.**

Read them. Test them. Challenge them. Adapt them. Improve them.

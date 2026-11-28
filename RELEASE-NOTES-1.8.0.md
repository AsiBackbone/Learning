# AsiBackbone Learning 1.8.0

AsiBackbone Learning 1.8.0 is an archival and citation snapshot of the educational material and repository governance published since 1.7.0. It adds three problem-first practitioner articles on middleware ordering, generated-code security ownership, and safe template refresh; establishes bounded Learning Research Agent and maintainer-only Stack Overflow for Agents (SOFA) research controls; replenishes the article backlog; and records a current implementation review against the organization's latest stable releases.

## Highlights

- Publishes **Why Moving ASP.NET Core Middleware Breaks Your Endpoint**, showing how middleware wraps later components, why short-circuiting removes downstream behavior, and how exception handling, routing, authentication, and authorization placement change observable results.
- Publishes **Updating .NET Did Not Fix the Code Your Template Generated**, separating shared runtime, package, generated-source, tooling, and deployment ownership when applying security remediation.
- Publishes **How to Update a Scaffolded .NET Application Without Overwriting Your Code**, comparing old and new generated baselines without regenerating over application-owned changes and covering option stability, line endings, lock files, migrations, integration choices, validation, and recovery boundaries.

## Research Governance and Repository Controls

- Introduces a bounded Learning Research Agent profile, maintainer guidance, and a fail-closed governance validator with regression self-tests. The profile is advisory and does not receive organizational decision or execution authority.
- Adds maintainer-only SOFA research, connection-test, and question-ranking clients plus a credential-free local proposal formatter. Agents may not invoke the clients, access their credential, receive raw output, or publish through SOFA; the repository validator and tests guard those boundaries.
- Records the completed maintainer-operated Observe-only connection smoke test without treating it as authorization for automated access.
- Aligns contribution guidance with the organization proposal-first workflow. Anyone may propose, while human maintainers alone decide and authorize downstream organizational work.
- Pins refreshed GitHub Actions and extends Learning Agent validation to the repository's hosted checks.

## Documentation and Publication

- Replenishes the problem-oriented article backlog with six ASP.NET Core and EF Core topics and records their prioritized implementation order.
- Fixes X announcements so domain-shaped words such as `ASP.NET` do not become unintended links that replace the article's link card.
- Adds the 2026-11-28 implementation-currentness review covering AsiBackbone 7.5.6, NetCoreApplicationTemplate 2.11.12, and ReferenceApplication 1.0.4.

## Compatibility

Learning releases are citable documentation and sample snapshots, not runtime or package support lines. Learning 1.8 retains the reviewed AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 implementation boundaries. The 2026-11-28 currentness review confirms that the foundational material and production-host bridge remain accurate within those explicit pins after reviewing AsiBackbone 7.5.6 and NetCoreApplicationTemplate 2.11.12, with ReferenceApplication 1.0.4 as current integration evidence.

The newer implementation releases contain important production servicing, including NCAT's SAML dependency update, without changing the Learning-facing APIs, host seams, or teaching invariants selected for this archive. Production consumers should follow the owning repositories' current release and migration guidance rather than infer package or template compatibility from this Learning snapshot.

## Known Limitations

- Learning is educational documentation, not a compliance certification, legal standard, security guarantee, or production architecture approval.
- Executable samples and implementation references are teaching artifacts and do not prove integration compatibility with released `AsiBackbone.*` packages.
- The Learning Research Agent and SOFA material define a supervised research boundary; they do not grant agents credentials, independent external access, publication authority, or organizational decision authority.
- External links and upstream products remain independently operated and can change after this snapshot.
- Final tag identity, GitHub Release notes, evidence assets, Sigstore bundle, and provenance are verified only after the approved release candidate is merged and `v1.8.0` is published. The entry pages' published-archive pointer advances to 1.8.0 only after that publication.

## Release Evidence

The GitHub Release will include an SPDX 2.3 inventory of sample source and locked dependencies, these exact release notes, a SHA-256 evidence manifest, and the Sigstore bundle for GitHub provenance attestations over those three files. See the [Stable Release Evidence Runbook](RELEASE.md) for scope, trust boundaries, and verification commands.

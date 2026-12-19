# AsiBackbone Learning 1.11.0

AsiBackbone Learning 1.11.0 is an educational-content and maintenance archival snapshot. It adds practical guidance for EF Core transaction boundaries, structured logging without request-object disclosure, interpreting passing ZAP gates with reviewed suppressions, and requesting bounded independent review of mathematical claims.

## New Educational Material

- **EF Core transaction boundaries:** [Do You Need an Explicit EF Core Transaction for This Save?](docs/articles/2026/when-explicit-ef-core-transaction-needed.md) distinguishes the atomicity of one `SaveChangesAsync` call from multi-save workflows, lost updates, retries, and remote side effects. Its fictional SQLite example exercises the documented boundaries with 26 test cases.
- **Minimal, queryable logging:** [Stop Logging Entire Request Objects to Debug One Failure](docs/articles/2026/stop-logging-entire-request-objects.md) replaces request-object dumps with a diagnostic allowlist, stable event identity, and narrow scopes. Its fictional `TestServer` example uses 19 test cases to demonstrate both the safer pattern and its limits.
- **Governed ZAP interpretation:** [Interpreting Passing ZAP Gates with Reviewed Suppressions](docs/security/interpreting-passing-zap-gates-with-reviewed-suppressions.md) separates scan execution, review, accepted suppression, and residual risk. A passing gate is evidence of a configured review process, not proof that an application is vulnerability-free.
- **Independent mathematical review:** [Can You Independently Check a Mathematical Claim? An Open Call for RCDS Review](docs/articles/2026/rcds-independent-mathematical-review.md) provides bounded review scopes and a reporting template for three RCDS investigations. It explicitly separates proof drafts, finite checks, and qualifying independent human review, and does not endorse or certify RCDS.

## Repository Maintenance

- Updates the centrally managed `Microsoft.NET.Test.Sdk` dependency and all affected sample lock files from 18.12.0 to 18.13.0.
- Refreshes the pinned CodeQL action from 4.39.5 to 4.39.6 across the CodeQL, OpenSSF Scorecard, and OWASP Dependency-Check workflows.
- Keeps the repository on the .NET 10.0.16 servicing baseline established by Learning 1.10.0.

## Compatibility

Learning releases are citable documentation and sample snapshots, not runtime or package support lines. This release keeps the executable samples on `net10.0` and does not change their documented architecture contracts. It retains the reviewed AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 teaching boundaries selected by the 2026-12-06 implementation-currentness review; production consumers should follow the owning repositories' current release and migration guidance.

## Known Limitations

- Learning is educational documentation, not a compliance certification, legal standard, security guarantee, production architecture approval, or mathematical endorsement.
- Passing examples and repository validation demonstrate the documented cases only; they do not establish production-provider semantics or prove the absence of sensitive-data disclosure, vulnerabilities, or mathematical gaps.
- External links and upstream products remain independently operated and can change after this snapshot.
- Final tag identity, GitHub Release notes, evidence assets, Sigstore bundle, and provenance are verified only after the approved release candidate is merged and `v1.11.0` is published. The entry pages' published-archive pointer remains at 1.10.0 until that publication.

## Release Evidence

The GitHub Release will include an SPDX 2.3 inventory of sample source and locked dependencies, these exact release notes, a SHA-256 evidence manifest, and the Sigstore bundle for GitHub provenance attestations over those three files. See the [Stable Release Evidence Runbook](RELEASE.md) for scope, trust boundaries, and verification commands.

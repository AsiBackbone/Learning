# AsiBackbone Learning 1.9.0

AsiBackbone Learning 1.9.0 is an archival and citation snapshot of the educational material and repository governance published since 1.8.0. It adds three problem-first practitioner articles on MCP tool-definition drift, safe API error responses, and startup configuration validation; adopts the organization's shared Content Security Policy on every published page; aligns release-evidence signing with the organization policy; and records a current implementation review against the organization's latest stable releases.

## Highlights

- Publishes **You Approved an MCP Tool Yesterday. What Changed Before It Ran?**, treating MCP tool metadata as untrusted, mutable input and separating catalog approval, per-call authorization, and response handling, with a fingerprint-checking host example and its stated limits.
- Publishes **Return Useful API Errors Without Leaking Exception Details**, showing why Problem Details is a format rather than a safety property and how one exception handler can return stable, correlatable errors without exposing exception text, stack traces, or secrets.
- Publishes **Catch Broken ASP.NET Core Configuration Before the First Request**, tracing which configuration provider wins, validating conditional options at host startup without printing values, and stating what startup validation does not cover.

## Site Security and Release Trust

- Every published page, including DocFX redirect pages, now declares the organization's shared `<meta>` Content Security Policy immediately after `<meta charset>`. A self-tested validator enforces the exact policy, its placement, script hashes, same-origin external scripts, and the absence of inline event handlers and `javascript:` URLs during documentation validation and before deployment.
- The release-evidence runbook now links the organization release artifact signing and supply-chain trust policy, records that native NuGet author signing is not applicable because Learning publishes no NuGet package, and adds a dated attestation inventory recheck through `v1.8.0`. Attestation coverage is documented from `v1.0.0`; the `v0.15.0` evidence, attached after that release was published, carries no attestation and is not backfilled.
- Pinned GitHub Actions receive maintenance updates.

## Documentation and Currentness

- Adds the 2026-12-06 implementation-currentness review covering AsiBackbone 7.5.7, NetCoreApplicationTemplate 2.11.13, and ReferenceApplication 1.0.5.
- Links the configuration and API-error articles from their related tutorials and records all three publications in the article backlog.

## Compatibility

Learning releases are citable documentation and sample snapshots, not runtime or package support lines. Learning 1.9 retains the reviewed AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 implementation boundaries. The 2026-12-06 currentness review confirms that the foundational material and production-host bridge remain accurate within those explicit pins after reviewing AsiBackbone 7.5.7 and NetCoreApplicationTemplate 2.11.13, with ReferenceApplication 1.0.5 as current integration evidence.

The newer implementation releases add security testing, release-trust and dependency servicing, including NCAT's further SAML dependency update, without changing the Learning-facing APIs, host seams, or teaching invariants selected for this archive. Production consumers should follow the owning repositories' current release and migration guidance rather than infer package or template compatibility from this Learning snapshot.

## Known Limitations

- Learning is educational documentation, not a compliance certification, legal standard, security guarantee, or production architecture approval.
- Executable samples, article examples, and implementation references are teaching artifacts and do not prove integration compatibility with released `AsiBackbone.*` packages.
- The Content Security Policy reduces the impact of injected script on the published site; it does not certify the site or the material as secure.
- External links and upstream products remain independently operated and can change after this snapshot.
- Final tag identity, GitHub Release notes, evidence assets, Sigstore bundle, and provenance are verified only after the approved release candidate is merged and `v1.9.0` is published. The entry pages' published-archive pointer advances to 1.9.0 only after that publication.

## Release Evidence

The GitHub Release will include an SPDX 2.3 inventory of sample source and locked dependencies, these exact release notes, a SHA-256 evidence manifest, and the Sigstore bundle for GitHub provenance attestations over those three files. See the [Stable Release Evidence Runbook](RELEASE.md) for scope, trust boundaries, and verification commands.

---
description: Review the dated scope, validation, and publication boundary for the Learning 1.12.0 release candidate.
---

# Learning 1.12.0 Release Readiness

**Review date:** 2026-12-25\
**Review outcome:** Prepared for maintainer review, subject to required pull-request checks, merge to protected `main`, and tag-bound publication checks.\
**Selected implementation baselines:** AsiBackbone [`v7.0.0`](https://github.com/AsiBackbone/AsiBackbone/releases/tag/v7.0.0) and NetCoreApplicationTemplate [`v2.11.2`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/releases/tag/v2.11.2)

This record prepares Learning 1.12.0 as an archival documentation-and-samples snapshot. The eventual protected-branch merge commit, not the branch state reviewed before merge, becomes the release candidate.

## Release Scope

- Added [Your EF Core InMemory Test Passed. What Did It Prove?](../articles/2026/ef-core-inmemory-test-what-it-proves.md) and linked it from the data-access tutorial. The examples compare foreign key and length enforcement across EF Core InMemory, SQLite and PostgreSQL.
- Updated the pinned GitHub Actions for CodeQL to 4.39.7, Harden-Runner to 2.24.1 and Pages artifact uploads to 5.0.1.

## Compatibility Statement

Learning 1.12 keeps executable samples on `net10.0` and the .NET 10.0.16 servicing baseline. It does not change a package published by Learning, a persisted schema, or the selected teaching API contracts. Historical pages that record earlier validation environments remain accurate dated evidence and are not rewritten.

Learning owns educational definitions, progressive explanations, tutorials, labs, and framework-neutral samples. AsiBackbone and NetCoreApplicationTemplate remain authoritative for released package and template names, signatures, runtime behavior, configuration, compatibility, migration requirements, security semantics, containers, and deployment guidance.

## Licensing Boundary Review

The component boundary remains explicit: documentation, prose, governance guidance, and educational material under `docs/`, `community/`, and repository-level project documents use CC BY 4.0; executable sample source under `samples/` uses MIT; and code snippets embedded in documentation receive the additional MIT permission recorded in `LICENSING.md`. No third-party material is re-licensed, and the release introduces no package, binary, container, or independently produced source archive.

## Published-Archive Pointer

`eng/published-learning-baseline.json` continues to select the completed 2026-12-06 currentness review. The manifest and three entry pages now identify [1.11.0](https://github.com/AsiBackbone/Learning/releases/tag/v1.11.0), published December 19, as the latest archive. Advance those links to 1.12.0 after publication.

## Local Validation Record

- SDK 10.0.405 restored the samples in locked mode. The Release build produced zero warnings and errors. All 414 sample tests passed without skips.
- All 14 implementation reviews were current across 13 pages. The API-reference validator checked 481 instructional files.
- The source markers selected archive 1.11.0 and the December 6 currentness review. The archive links and release notes remain separate from the 1.12.0 publication step.
- Agent governance checks and 31 offline tests passed. Release-evidence fixtures rejected an altered subject and an untrusted signer.
- Formatting, strict DocFX, rendered archive markers, content security policy, page metadata, sitemap and feed validation passed locally. External link validation remains a hosted check.

The article describes separate provider experiments. The sample suite count above excludes those experiments.

## Release Evidence and Publication Boundary

The [Stable Release Evidence Runbook](https://github.com/AsiBackbone/Learning/blob/main/RELEASE.md) requires publication from a clean commit on protected `main`. The release-triggered workflow must generate, attest, upload, and anonymously verify:

- `learning-samples-1.12.0.spdx.json`;
- `learning-1.12.0-release-notes.md`;
- `release-evidence-manifest.json`;
- `release-evidence.sigstore.json`.

Those assets and their provenance cannot exist before publication. Tag identity, release-note identity, attestations, signatures, and downloads are post-merge gates and are not complete in this preparation pull request.

## Release Approval Checklist

- [x] Learning 1.12 release notes, changelog, citation metadata, and current-release messaging describe the intended scope.
- [x] The documentation/sample/tooling licensing boundary has been reviewed.
- [x] Required local release validation passes and is recorded above.
- [ ] Required pull-request checks pass on the final release-preparation commit.
- [ ] The approved release candidate is merged to protected `main`.
- [ ] `v1.12.0` and its GitHub Release are created from the approved merge commit using the reviewed release notes.
- [ ] The release-triggered evidence workflow publishes, attests, and verifies all durable assets.
- [ ] The published-archive pointer and entry-page archive links advance to 1.12.0 after publication.

The unchecked controls are deliberately deferred to their local-validation, pull-request, protected-branch, or release-triggered execution boundaries.

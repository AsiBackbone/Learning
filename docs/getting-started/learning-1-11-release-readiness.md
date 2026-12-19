---
description: Review the dated scope, validation, and publication boundary for the Learning 1.11.0 release candidate.
---

# Learning 1.11.0 Release Readiness

**Review date:** 2026-12-19\
**Review outcome:** Approved locally as a release candidate, subject to required pull-request checks, merge to protected `main`, and tag-bound publication checks.\
**Selected implementation baselines:** AsiBackbone [`v7.0.0`](https://github.com/AsiBackbone/AsiBackbone/releases/tag/v7.0.0) and NetCoreApplicationTemplate [`v2.11.2`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/releases/tag/v2.11.2)

This record prepares Learning 1.11.0 as an archival documentation-and-samples snapshot. The eventual protected-branch merge commit, not the branch state reviewed before merge, becomes the release candidate.

## Release Scope

- **Educational material:** the release adds articles about EF Core transaction boundaries, minimal structured logging, and bounded independent mathematical review, plus security guidance for interpreting passing ZAP gates with reviewed suppressions.
- **Review pathway:** the RCDS review material distinguishes proof drafts, finite computational checks, and qualifying independent human review, and it does not present Learning as endorsing or certifying RCDS.
- **Maintenance:** the sample dependency graph moves to `Microsoft.NET.Test.Sdk` 18.13.0, and the CodeQL action pin moves to 4.39.6 in three security workflows.
- **Archive continuity:** current-facing entry pages continue to identify Learning 1.10.0 as the completed archive while the 1.11.0 tag remains a post-merge publication control.
- **Currentness evidence:** the release retains the 2026-12-06 implementation-currentness review and its selected AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 teaching boundaries.

## Compatibility Statement

Learning 1.11 keeps executable samples on `net10.0` and the .NET 10.0.16 servicing baseline. It does not change a package published by Learning, a persisted schema, or the selected teaching API contracts. Historical pages that record earlier validation environments remain accurate dated evidence and are not rewritten.

Learning owns educational definitions, progressive explanations, tutorials, labs, and framework-neutral samples. AsiBackbone and NetCoreApplicationTemplate remain authoritative for released package and template names, signatures, runtime behavior, configuration, compatibility, migration requirements, security semantics, containers, and deployment guidance.

## Licensing Boundary Review

The component boundary remains explicit: documentation, prose, governance guidance, and educational material under `docs/`, `community/`, and repository-level project documents use CC BY 4.0; executable sample source under `samples/` uses MIT; and code snippets embedded in documentation receive the additional MIT permission recorded in `LICENSING.md`. No third-party material is re-licensed, and the release introduces no package, binary, container, or independently produced source archive.

## Published-Archive Pointer

`eng/published-learning-baseline.json` continues to select the completed 2026-12-06 currentness review. Its `publishedArchive` pointer, and the archive links on the home page, Getting Started, and README, continue to select 1.10.0 because `v1.11.0` is not yet published. A follow-up change advances them to 1.11.0 only after the GitHub Release is published.

## Local Validation Record

- [x] Repository diff contains no whitespace errors.
- [x] Implementation-currentness release gate passes.
- [x] Release-marker validation passes in source and rendered HTML.
- [x] Documentation and repository validators pass without warnings or errors.
- [x] Samples restore in locked mode, build cleanly, pass formatting verification, and pass all tests.
- [x] Release-evidence generation, identity, hashing, and tamper-rejection tests pass.

The 2026-12-19 local run used SDK 10.0.405 with .NET and ASP.NET Core runtime 10.0.16. All 36 projects in `Samples.slnx` restored in locked mode, built in Release with zero warnings and errors, passed formatting verification, and passed all 414 tests with no failures or skips. NuGet's direct-and-transitive audit reported no known vulnerable packages from the configured source.

The implementation-currentness gate reported all 14 reviews current, the API-reference validator checked 478 instructional files, and strict DocFX built 181 conceptual pages with zero warnings and errors. Release markers selected archive 1.10.0 and currentness review 2026-12-06 in source and rendered output; the Content Security Policy validator passed 122 self-test cases and every rendered page; the sitemap contained 178 canonical URLs and the RSS feed contained 53 items. The Learning Research governance validator and its 31 offline tests passed without invoking an external research client. Release-evidence tests generated the expected subjects and rejected an altered subject and an untrusted signer identity. General external-link validation remains a required hosted pull-request check because the pinned Lychee runner and authenticated network context are supplied by GitHub Actions.

## Release Evidence and Publication Boundary

The [Stable Release Evidence Runbook](https://github.com/AsiBackbone/Learning/blob/main/RELEASE.md) requires publication from a clean commit on protected `main`. The release-triggered workflow must generate, attest, upload, and anonymously verify:

- `learning-samples-1.11.0.spdx.json`;
- `learning-1.11.0-release-notes.md`;
- `release-evidence-manifest.json`;
- `release-evidence.sigstore.json`.

Those assets and their provenance cannot exist before publication. Tag identity, release-note identity, attestations, signatures, and downloads are post-merge gates and are not complete in this preparation pull request.

## Release Approval Checklist

- [x] Learning 1.11 release notes, changelog, citation metadata, and current-release messaging describe the intended scope.
- [x] The documentation/sample/tooling licensing boundary has been reviewed.
- [x] Required local release validation passes and is recorded above.
- [ ] Required pull-request checks pass on the final release-preparation commit.
- [ ] The approved release candidate is merged to protected `main`.
- [ ] `v1.11.0` and its GitHub Release are created from the approved merge commit using the reviewed release notes.
- [ ] The release-triggered evidence workflow publishes, attests, and verifies all durable assets.
- [ ] The published-archive pointer and entry-page archive links advance to 1.11.0 after publication.

The unchecked controls are deliberately deferred to their local-validation, pull-request, protected-branch, or release-triggered execution boundaries.

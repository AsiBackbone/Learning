---
description: Review the dated scope, validation, and publication boundary for the Learning 1.10.0 release candidate.
---

# Learning 1.10.0 Release Readiness

**Review date:** 2026-12-12\
**Review outcome:** Approved locally as a release candidate, subject to required pull-request checks, merge to protected `main`, and tag-bound publication checks.\
**Selected implementation baselines:** AsiBackbone [`v7.0.0`](https://github.com/AsiBackbone/AsiBackbone/releases/tag/v7.0.0) and NetCoreApplicationTemplate [`v2.11.2`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/releases/tag/v2.11.2)

This record prepares Learning 1.10.0 as an archival documentation-and-samples snapshot. The eventual protected-branch merge commit, not the branch state reviewed before merge, becomes the release candidate.

## Release Scope

- **Security servicing:** the repository pins .NET SDK 10.0.405, which carries runtime 10.0.16, and the executable samples resolve `Microsoft.AspNetCore.TestHost` 10.0.16 through centrally managed exact versions and committed lock files.
- **Maintenance:** the release range includes DocFX, xUnit v3, Visual Studio runner, and hardened GitHub Actions runner updates merged after the 1.9.0 tag. The release-preparation change also updates the DocFX-template and sitemap validators to compile without the analyzer warnings exposed by SDK 10.0.405.
- **Archive continuity:** current-facing entry pages advance to the completed Learning 1.9.0 archive while the 1.10.0 tag remains a post-merge publication control.
- **Currentness evidence:** the release retains the 2026-12-06 implementation-currentness review and its selected AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 teaching boundaries.

## Compatibility Statement

Learning 1.10 keeps executable samples on `net10.0` while raising the minimum 10.0.4xx SDK patch from 10.0.400 to 10.0.405. It does not change a package published by Learning, a persisted schema, or the selected teaching API contracts. Historical pages that record validation with earlier SDK patches remain accurate dated evidence and are not rewritten.

Learning owns educational definitions, progressive explanations, tutorials, labs, and framework-neutral samples. AsiBackbone and NetCoreApplicationTemplate remain authoritative for released package and template names, signatures, runtime behavior, configuration, compatibility, migration requirements, security semantics, containers, and deployment guidance.

## Licensing Boundary Review

The component boundary remains explicit: documentation, prose, governance guidance, and educational material under `docs/`, `community/`, and repository-level project documents use CC BY 4.0; executable sample source under `samples/` uses MIT; and code snippets embedded in documentation receive the additional MIT permission recorded in `LICENSING.md`. No third-party material is re-licensed, and the release introduces no package, binary, container, or independently produced source archive.

## Published-Archive Pointer

`eng/published-learning-baseline.json` continues to select the completed 2026-12-06 currentness review. Its `publishedArchive` pointer, and the archive links on the home page, Getting Started, and README, now select 1.9.0 because `v1.9.0` is published. A follow-up change advances them to 1.10.0 only after the GitHub Release is published.

## Local Validation Record

- [x] Repository diff contains no whitespace errors.
- [x] Implementation-currentness release gate passes.
- [x] Release-marker validation passes in source and rendered HTML.
- [x] Documentation and repository validators pass without warnings or errors.
- [x] Samples restore in locked mode, build cleanly, pass formatting verification, and pass all tests.
- [x] Release-evidence generation, identity, hashing, and tamper-rejection tests pass.

The 2026-12-12 local run used SDK 10.0.405 with .NET and ASP.NET Core runtime 10.0.16. All 36 projects in `Samples.slnx` restored in locked mode, built in Release with zero warnings and errors, passed formatting verification, and passed all 414 tests with no failures or skips. NuGet's direct-and-transitive vulnerability audit reported no known vulnerable packages from NuGet.org for any project.

The documentation review covered 13 case studies and 20 labs. No current prerequisite or dependency reference in those surfaces remained on SDK 10.0.400, SDK 10.0.404, or ASP.NET Core 10.0.15; dated historical observations remain unchanged. The implementation-currentness gate reported all 14 reviews current, the API-reference validator checked 471 instructional files, and the organization-link validator resolved 308 pinned AsiBackbone source links. Strict DocFX built 175 conceptual pages with zero warnings and errors; release markers selected archive 1.9.0 and currentness review 2026-12-06; the Content Security Policy validator passed 122 self-test cases and every rendered page; the sitemap contained 172 canonical URLs and the RSS feed contained 49 items. Release-evidence tests also rejected an altered subject and an untrusted signer identity. General external-link validation remains a required hosted pull-request check because the pinned Lychee runner and authenticated network context are supplied by GitHub Actions.

## Release Evidence and Publication Boundary

The [Stable Release Evidence Runbook](https://github.com/AsiBackbone/Learning/blob/main/RELEASE.md) requires publication from a clean commit on protected `main`. The release-triggered workflow must generate, attest, upload, and anonymously verify:

- `learning-samples-1.10.0.spdx.json`;
- `learning-1.10.0-release-notes.md`;
- `release-evidence-manifest.json`;
- `release-evidence.sigstore.json`.

Those assets and their provenance cannot exist before publication. Tag identity, release-note identity, attestations, signatures, and downloads are post-merge gates and are not complete in this preparation pull request.

## Release Approval Checklist

- [x] Learning 1.10 release notes, changelog, citation metadata, and current-release messaging describe the intended scope.
- [x] The .NET 10.0.16 security-servicing baseline is represented by SDK 10.0.405, ASP.NET Core TestHost 10.0.16, and committed locked dependency graphs.
- [x] The documentation/sample/tooling licensing boundary has been reviewed.
- [x] Required local release validation passes and is recorded above.
- [ ] Required pull-request checks pass on the final release-preparation commit.
- [ ] The approved release candidate is merged to protected `main`.
- [ ] `v1.10.0` and its GitHub Release are created from the approved merge commit using the reviewed release notes.
- [ ] The release-triggered evidence workflow publishes, attests, and verifies all durable assets.
- [ ] The published-archive pointer and entry-page archive links advance to 1.10.0 after publication.

The unchecked controls are deliberately deferred to their local-validation, pull-request, protected-branch, or release-triggered execution boundaries.

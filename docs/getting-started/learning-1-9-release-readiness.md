---
description: Review the dated scope, validation, and publication boundary for the Learning 1.9.0 release candidate.
---

# Learning 1.9.0 Release Readiness

**Review date:** 2026-12-06\
**Review outcome:** Approved locally as a release candidate, subject to required pull-request checks, merge to protected `main`, and tag-bound publication checks.\
**Selected implementation baselines:** AsiBackbone [`v7.0.0`](https://github.com/AsiBackbone/AsiBackbone/releases/tag/v7.0.0) and NetCoreApplicationTemplate [`v2.11.2`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/releases/tag/v2.11.2)

This record prepares Learning 1.9.0 as an archival documentation-and-samples snapshot. The eventual protected-branch merge commit, not the branch state reviewed before merge, becomes the release candidate.

## Release Scope

- **Practitioner articles:** three new problem-first publications cover MCP tool-definition changes after approval, useful API errors that do not leak exception details, and validating ASP.NET Core configuration at host startup.
- **Site security:** every published page, including DocFX redirect pages, declares the organization's shared meta Content Security Policy, and a self-tested validator enforces it during documentation validation and before deployment.
- **Release trust:** the release-evidence runbook links the organization release artifact signing and supply-chain trust policy, records that native NuGet author signing is not applicable to Learning, and adds a dated attestation inventory recheck through `v1.8.0`.
- **Maintenance:** pinned GitHub Actions receive maintenance updates.
- **Currentness evidence:** the release-neutral 2026-12-06 review retains the selected AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 teaching boundaries after reviewing AsiBackbone 7.5.7 and NCAT 2.11.13, with ReferenceApplication 1.0.5 as current integration evidence. This release record applies that decision to Learning 1.9.

## Compatibility Statement

Learning 1.9 remains aligned with the reviewed AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 implementation boundaries. The release-neutral [2026-12-06 implementation-currentness review](implementation-currentness-review-2026-12-06.md) checked AsiBackbone 7.5.7, NetCoreApplicationTemplate 2.11.13, and ReferenceApplication 1.0.5 and retained the selected pins; this readiness record applies that decision to the 1.9 archive. This release does not change a package, binary, runtime contract, persisted schema, or support line. Earlier Learning release records remain historical snapshots.

Learning owns educational definitions, progressive explanations, tutorials, labs, and framework-neutral samples. AsiBackbone and NetCoreApplicationTemplate remain authoritative for released package and template names, signatures, runtime behavior, configuration, compatibility, migration requirements, security semantics, containers, and deployment guidance.

## Licensing Boundary Review

The component boundary remains explicit: documentation, prose, governance guidance, and educational material under `docs/`, `community/`, and repository-level project documents use CC BY 4.0; executable sample source under `samples/` uses MIT; and code snippets embedded in documentation, including the new articles' examples, receive the additional MIT permission recorded in `LICENSING.md`. No third-party material is re-licensed, and the release introduces no package, binary, container, or independently produced source archive.

## Published-Archive Pointer

`eng/published-learning-baseline.json` now selects the completed 2026-12-06 currentness review. Its `publishedArchive` pointer, and the archive links on the home page, Getting Started, and README, remain at 1.8.0 because `v1.9.0` does not exist until publication. A follow-up change advances them to 1.9.0 only after the GitHub Release is published.

## Local Validation Record

- [x] Repository diff contains no whitespace errors.
- [x] Implementation-currentness self-tests and the release-mode `--require-current` gate pass.
- [x] AsiBackbone API-reference validator self-tests and current-reference validation pass.
- [x] Release-marker self-tests and source and rendered-site validation pass.
- [x] Organization-link validator self-tests and repository-object validation pass.
- [x] Learning Agent governance self-tests and live-profile validation pass.
- [x] Offline SOFA helper and client tests pass without credentials or live network access.
- [x] DocFX template, landing-page, Content Security Policy, site, sitemap, feed, IndexNow, X-publisher, and metadata validation pass without documentation warnings or errors.
- [x] Samples restore in locked mode, build cleanly, pass formatting verification, and pass all tests.
- [x] Release-evidence generation, identity, hashing, and tamper-rejection tests pass.

The 2026-12-06 local run passed 7 governance-validator assertions and 31 offline SOFA tests, validated 468 instructional files for current AsiBackbone API references, reported 14 current implementation reviews with no behind or stale current pages, and checked 308 organization repository-object links. The release-marker check confirmed archive `v1.8.0` and currentness review 2026-12-06 in source and rendered HTML. The strict DocFX build processed 174 conceptual pages with zero warnings and zero errors, and the Content Security Policy validator passed its 122 self-test cases and confirmed the policy on every built page before and after metadata rewriting. The generated sitemap contained 171 canonical indexable URLs, the RSS feed contained 49 items, and the sample suite passed all 414 tests with no failures or skips after locked restore, a clean build with zero warnings, and formatting verification. Release-evidence tests also rejected an altered subject and an untrusted signer identity. General external-link validation remains a required hosted pull-request check because the pinned Lychee runner and authenticated network context are supplied by GitHub Actions.

## Release Evidence and Publication Boundary

The [Stable Release Evidence Runbook](https://github.com/AsiBackbone/Learning/blob/main/RELEASE.md) requires publication from a clean commit on protected `main`. The release-triggered workflow must generate, attest, upload, and anonymously verify:

- `learning-samples-1.9.0.spdx.json`;
- `learning-1.9.0-release-notes.md`;
- `release-evidence-manifest.json`;
- `release-evidence.sigstore.json`.

Those assets and their provenance cannot exist before publication. Tag identity, release-note identity, attestations, signatures, and downloads are post-merge gates and are not complete in this preparation pull request.

## Release Approval Checklist

- [x] Learning 1.9 release notes, changelog, citation metadata, and current-release messaging describe the intended scope.
- [x] The implementation-currentness review records why the selected AsiBackbone `v7.0.0` and NetCoreApplicationTemplate `v2.11.2` baselines remain deliberate.
- [x] The documentation/sample/tooling licensing boundary has been reviewed.
- [x] Required local release validation passes and is recorded above.
- [ ] Required pull-request checks pass on the final release-preparation commit.
- [ ] The approved release candidate is merged to protected `main`.
- [ ] `v1.9.0` and its GitHub Release are created from the approved merge commit using the reviewed release notes.
- [ ] The release-triggered evidence workflow publishes, attests, and verifies all durable assets.
- [ ] The published-archive pointer and entry-page archive links advance to 1.9.0 after publication.

The unchecked controls are deliberately deferred to their pull-request, protected-branch, or release-triggered execution boundaries.

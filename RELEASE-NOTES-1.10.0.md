# AsiBackbone Learning 1.10.0

AsiBackbone Learning 1.10.0 is a security-maintenance archival snapshot. It establishes .NET 10.0.16 as the repository baseline, refreshes sample test dependencies and build tooling, and carries forward the educational material published in Learning 1.9.0.

## .NET 10.0.16 Security Baseline

- `global.json` now pins .NET SDK 10.0.405, the 10.0.4xx SDK that includes the .NET 10.0.16 runtime.
- Executable sample projects continue to target `net10.0`; their ASP.NET Core test-host dependency and committed lock files now resolve `Microsoft.AspNetCore.TestHost` 10.0.16.
- The baseline update incorporates Microsoft's December 2026 .NET servicing fixes into repository builds and sample validation. It does not claim that educational examples certify an application as secure or replace application-specific advisory review.
- All 36 executable sample projects restore, build, format, and test under SDK 10.0.405/runtime 10.0.16; NuGet's direct-and-transitive audit reports no known vulnerable packages from the configured source.

## Repository Maintenance

- Carries forward the DocFX and template-baseline, xUnit v3, Visual Studio runner, and hardened GitHub Actions runner maintenance updates merged after the Learning 1.9.0 tag.
- Updates the DocFX-template and sitemap validators to compile without the analyzer warnings exposed by SDK 10.0.405.
- Advances the published-archive links to the completed Learning 1.9.0 release.
- Revalidates the 13 case studies, 20 labs, and their pinned organization-source references; no current prerequisite or dependency reference remains on the prior .NET servicing level.

## Compatibility

Learning releases are citable documentation and sample snapshots, not runtime or package support lines. This release keeps the samples on `net10.0` and does not change their documented architecture contracts. It retains the reviewed AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 teaching boundaries selected by the 2026-12-06 implementation-currentness review; production consumers should follow the owning repositories' current release and migration guidance.

## Known Limitations

- Learning is educational documentation, not a compliance certification, legal standard, security guarantee, or production architecture approval.
- The .NET servicing baseline covers repository builds and executable samples; it does not rewrite historical article records or demonstrate that unrelated deployment artifacts have been patched.
- External links and upstream products remain independently operated and can change after this snapshot.
- Final tag identity, GitHub Release notes, evidence assets, Sigstore bundle, and provenance are verified only after the approved release candidate is merged and `v1.10.0` is published. The entry pages' published-archive pointer remains at 1.9.0 until that publication.

## Release Evidence

The GitHub Release will include an SPDX 2.3 inventory of sample source and locked dependencies, these exact release notes, a SHA-256 evidence manifest, and the Sigstore bundle for GitHub provenance attestations over those three files. See the [Stable Release Evidence Runbook](RELEASE.md) for scope, trust boundaries, and verification commands.

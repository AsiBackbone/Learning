---
description: Review AsiBackbone 7.5.7, NetCoreApplicationTemplate 2.11.13 and ReferenceApplication 1.0.5 against Learning's selected implementation boundaries.
---

# Implementation Currentness Review: 2026-12-06

**Review date:** 2026-12-06\
**Review outcome:** Retain AsiBackbone `v7.0.0` and NetCoreApplicationTemplate `v2.11.2` as Learning's selected implementation baselines.\
**Newer releases reviewed:** AsiBackbone [`v7.5.7`](https://github.com/AsiBackbone/AsiBackbone/releases/tag/v7.5.7), commit [`a84521b2727b6ce7a3ed8b3ad5b42c8656435fe9`](https://github.com/AsiBackbone/AsiBackbone/commit/a84521b2727b6ce7a3ed8b3ad5b42c8656435fe9); NetCoreApplicationTemplate [`v2.11.13`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/releases/tag/v2.11.13), commit [`10a13c984ea3ac5d4543bf7653c94bc0bc944c9f`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/commit/10a13c984ea3ac5d4543bf7653c94bc0bc944c9f); and ReferenceApplication [`v1.0.5`](https://github.com/AsiBackbone/ReferenceApplication/releases/tag/v1.0.5), commit [`687abb54b8c44c3efaf91d702e6a9d6dd04bef3b`](https://github.com/AsiBackbone/ReferenceApplication/commit/687abb54b8c44c3efaf91d702e6a9d6dd04bef3b)

Learning releases are archival documentation-and-samples snapshots. A newer compatible implementation release does not silently redefine an already reviewed teaching boundary. This review checks whether the newer releases invalidate Learning's selected pins; it does not claim that `v7.0.0` or `v2.11.2` is the newest recommended dependency for a new production application.

ReferenceApplication is reviewed as the stable integration example that exercises current AsiBackbone and NCAT releases together. It provides integration evidence, but it does not define Learning's teaching contracts or prove that its arrangement is appropriate for every application.

## What Changed Since the Previous Review

AsiBackbone 7.5.7 adds bounded, loopback-only OWASP ZAP dynamic application security testing to CI, adopts the organization release artifact signing policy (native NuGet author signing is not required, and NuGet.org repository signatures are verified after publication), applies the shared meta Content Security Policy to its documentation site, and services pinned workflow dependencies. Its plain ASP.NET Core sample now sends `X-Content-Type-Options: nosniff` and stores SQLite `DateTimeOffset` values with a sortable conversion, correcting defects the scan found in that sample. It changes no stable public signature, durable schema, canonical wire value, package ID, namespace, target framework, documented default, shipped runtime dependency declaration or runtime decision behavior, and assemblies retain `AssemblyVersion` `7.0.0.0`.

NetCoreApplicationTemplate 2.11.13 updates `Sustainsys.Saml2.AspNetCore2` from 2.11.1 to 2.11.2, refreshes the affected lock files and the pinned .NET 10 container image digests, and keeps Serilog on its .NET 10-aligned line until the coordinated .NET 11 migration. It adds a bounded OWASP ZAP scan of the package-generated application, documentation Content Security Policy enforcement, the organization signing posture and a bit-for-bit repeatability check. The package ID, template identities, short name, supported options, public application surface and `net10.0` target remain unchanged.

ReferenceApplication 1.0.5 adopts AsiBackbone 7.5.7 and refreshes its raw NCAT baseline to 2.11.13, including the SAML dependency and container-image servicing, and adds gated OWASP ZAP scans of its disposable CI hosts. Its stable `1.x` HTTP surface, reason codes, configuration contract, persisted schema and extension points remain unchanged. This confirms that the current implementation pair can be integrated without changing the Learning-owned decision-before-execution model or the host seams mapped by Learning's bridge.

## Review Results

| Reviewed surface | Evidence | Decision |
| --- | --- | --- |
| Five foundational tutorials, samples and labs | They use Learning-owned models and remain explicit about decision-before-execution, receipts, acknowledgment, capability and host ownership. AsiBackbone 7.5.7 preserves the stable 7.x runtime surface and behavior. | Retain the `v7.0.0` review metadata. |
| Production-host bridge | The mapped dependency-injection, middleware, persistence, audit and application-service seams remain present. NCAT 2.11.13 changes a dependency, container digests and repository validation without changing its template identity, supported options, target framework or public application surface. ReferenceApplication 1.0.5 continues to integrate the two current releases through those seams. | Retain the version-pinned `v7.0.0` and `v2.11.2` bridge. Direct production adopters to the owning repositories for current package, template, container and restore guidance. |
| Capability, evidence and authorization guidance | AsiBackbone 7.5.7 preserves the stable 7.x API, schemas, defaults and runtime decision behavior. Its scanning and signing changes govern repository validation and release trust rather than application execution. | Existing Learning definitions and zero-execution invariants remain accurate. |
| Upstream sample corrections | The `nosniff` header and SQLite `DateTimeOffset` conversion corrections apply to AsiBackbone's own plain ASP.NET Core sample. Learning's bridge links that repository at the pinned `v7.0.0` tag and does not teach either behavior as part of its selected seams. | No Learning change. Readers adapting the upstream sample should start from the owning repository's current release. |
| Generated-host, authentication and container assumptions | NCAT 2.11.13 services its generated SAML dependency and container digests. It does not modify applications previously generated from an older template package. Learning's bridge does not teach SAML configuration or container digests as part of its selected seams. | Keep the 2.11.2 teaching specimen. Existing applications that use SAML must assess and adopt the serviced dependency themselves; installing a newer template affects future scaffolds only. |
| Current integration example | ReferenceApplication 1.0.5 adopts AsiBackbone 7.5.7 and NCAT 2.11.13 while retaining its stable 1.x contract. | Continue describing ReferenceApplication as the stable integration example, not as a product or as the definition of either upstream contract. |

## Why the Pins Remain Deliberate

Moving either selected baseline would require a separate adoption change: every implementation-dependent page and source link would need review, the bridge would need to describe the newer runtime and generated-host contracts, and executable coverage would need to support any newly taught integration. The reviewed patches add security testing, release-trust and dependency servicing, including NCAT's further SAML dependency update, but they do not add a Learning-facing API, change a mapped host seam or correct a Learning teaching invariant.

Repeat the adoption decision when a later Learning archive is prepared, when a package-facing page begins teaching newer released APIs, when a generated-host seam used by Learning changes, or when a learner report shows that the retained pins cause incorrect guidance.

Use the [AsiBackbone 7.0 Compatibility and API Boundary](asibackbone-7-api-boundary.md) for the exact selected package surface and [From Learning Samples to a Production Host](from-learning-samples-to-production-host.md) for the selected host bridge. Use the owning repositories' latest release and migration documentation when building or upgrading a production application.

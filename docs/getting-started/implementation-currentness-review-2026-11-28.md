---
description: Review AsiBackbone 7.5.6, NetCoreApplicationTemplate 2.11.12 and ReferenceApplication 1.0.4 against Learning's selected implementation boundaries.
---

# Implementation Currentness Review: 2026-11-28

**Review date:** 2026-11-28\
**Review outcome:** Retain AsiBackbone `v7.0.0` and NetCoreApplicationTemplate `v2.11.2` as the reviewed Learning 1.7 implementation baselines.\
**Newer releases reviewed:** AsiBackbone [`v7.5.6`](https://github.com/AsiBackbone/AsiBackbone/releases/tag/v7.5.6), commit [`a3971f2c9c3d17e8ca5309892447f0cca09a0077`](https://github.com/AsiBackbone/AsiBackbone/commit/a3971f2c9c3d17e8ca5309892447f0cca09a0077); NetCoreApplicationTemplate [`v2.11.12`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/releases/tag/v2.11.12), commit [`f8520af7173b9ca73711681f6e72fdd2cf1afa71`](https://github.com/AsiBackbone/NetCoreApplicationTemplate/commit/f8520af7173b9ca73711681f6e72fdd2cf1afa71); and ReferenceApplication [`v1.0.4`](https://github.com/AsiBackbone/ReferenceApplication/releases/tag/v1.0.4), commit [`229a748a020f897cd97fa04297f25ad91728b79e`](https://github.com/AsiBackbone/ReferenceApplication/commit/229a748a020f897cd97fa04297f25ad91728b79e)

Learning releases are archival documentation-and-samples snapshots. A newer compatible implementation release does not silently redefine an already reviewed teaching boundary. This review checks whether the newer releases invalidate Learning's selected pins; it does not claim that `v7.0.0` or `v2.11.2` is the newest recommended dependency for a new production application.

ReferenceApplication is reviewed as the stable integration example that exercises current AsiBackbone and NCAT releases together. It provides integration evidence, but it does not define Learning's teaching contracts or prove that its arrangement is appropriate for every application.

## What Changed Since the Previous Review

AsiBackbone 7.5.5 services .NET 10 dependencies and corrects assembly informational versions while retaining the stable 7.x public API, binary assembly identity, schemas, wire values, documented defaults and runtime decision behavior. AsiBackbone 7.5.6 adds proposal and assurance-agent governance, services sample and development dependencies, and strengthens analyzer and generated-template package validation. It changes no stable public signature, shipped runtime dependency declaration, target framework or runtime decision behavior.

NetCoreApplicationTemplate 2.11.12 updates `Sustainsys.Saml2.AspNetCore2` from 2.11.0 to its upstream 2.11.1 security release, refreshes the affected lock files and license inventory, services test and workflow dependencies, and refreshes pinned .NET 10 container image digests. It also adds repository assurance guidance and validates that maintainer-only agent material is excluded from the packed template and generated scaffold. The package ID, template identities, short name, supported options, public application surface and `net10.0` target remain unchanged.

ReferenceApplication 1.0.4 adopts AsiBackbone 7.5.6 and refreshes its raw NCAT baseline to 2.11.12, including the SAML dependency and container-image servicing. Its stable `1.x` compatibility contract remains in effect. This confirms that the current implementation pair can be integrated without changing the Learning-owned decision-before-execution model or the host seams mapped by Learning's bridge.

## Review Results

| Reviewed surface | Evidence | Decision |
| --- | --- | --- |
| Five foundational tutorials, samples and labs | They use Learning-owned models and remain explicit about decision-before-execution, receipts, acknowledgment, capability and host ownership. AsiBackbone 7.5.5 and 7.5.6 preserve the stable 7.x runtime surface and behavior. | Retain the `v7.0.0` review metadata. |
| Production-host bridge | The mapped dependency-injection, middleware, persistence, audit and application-service seams remain present. NCAT 2.11.12 changes dependencies, container digests and repository controls without changing its template identity, supported options, target framework or public application surface. ReferenceApplication 1.0.4 continues to integrate the two current releases through those seams. | Retain the version-pinned `v7.0.0` and `v2.11.2` bridge. Direct production adopters to the owning repositories for current package, template, container and restore guidance. |
| Capability, evidence and authorization guidance | AsiBackbone 7.5.6 preserves the stable 7.x API, schemas, defaults and runtime decision behavior. Its proposal controls and assurance-agent profiles govern repository work rather than application execution. | Existing Learning definitions and zero-execution invariants remain accurate. |
| Generated-host, authentication and container assumptions | NCAT 2.11.12 services its generated SAML dependency and container digests. It does not modify applications previously generated from an older template package. Learning's bridge does not teach SAML configuration or container digests as part of its selected seams. | Keep the 2.11.2 teaching specimen. Existing applications that use SAML must assess and adopt the serviced dependency themselves; installing a newer template affects future scaffolds only. |
| Current integration example | ReferenceApplication 1.0.4 adopts AsiBackbone 7.5.6 and NCAT 2.11.12 while retaining its stable 1.x contract. | Continue describing ReferenceApplication as the stable integration example, not as a product or as the definition of either upstream contract. |

## Why the Pins Remain Deliberate

Moving either selected baseline would require a separate adoption change: every implementation-dependent page and source link would need review, the bridge would need to describe the newer runtime and generated-host contracts, and executable coverage would need to support any newly taught integration. The reviewed patches contain important production servicing, especially NCAT's SAML dependency update, but they do not add a Learning-facing API, change a mapped host seam or correct a Learning teaching invariant.

Repeat the adoption decision when a later Learning archive is prepared, when a package-facing page begins teaching newer released APIs, when a generated-host seam used by Learning changes, or when a learner report shows that the retained pins cause incorrect guidance.

Use the [AsiBackbone 7.0 Compatibility and API Boundary](asibackbone-7-api-boundary.md) for the exact selected package surface and [From Learning Samples to a Production Host](from-learning-samples-to-production-host.md) for the selected host bridge. Use the owning repositories' latest release and migration documentation when building or upgrading a production application.

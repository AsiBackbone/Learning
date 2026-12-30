---
description: RCDS-005 has recorded arguments and finite checks, but its independent review remains open. Choose one bounded scope and report exactly what you checked.
title: Independent Review Requested for RCDS-005
author: Christopher D. Cavell
published: "2026-12-12"
summary: RCDS-005 studies the even and odd coordinate splitting of real square-summable sequences. Its definitions, literature search, arguments, counterexamples, observation comparison, and finite computational checks are public, but AI-assisted drafting and maintainer self-review are not independent scrutiny. This request identifies one immutable review snapshot and four bounded scopes so a reviewer can check only the mathematics or record discipline they are qualified to assess, state what they did and did not check, and keep every resulting correction traceable.
feed: true
x_post: RCDS-005 has proofs and finite checks, but independent review is still open. Choose one bounded scope and report what you checked.
x_hashtags:
  - DotNet
  - SoftwareArchitecture
x_question: "Which scope can you independently check?"
---

# Independent Review Requested for RCDS-005

**Pattern classification:** General learning material

**Publication type:** Community review request

**Difficulty:** Advanced

**Prerequisites:** Functional analysis or order theory is needed for the mathematical scopes. Experience reviewing research records, attribution, or reproducible computation is sufficient for the record-integrity scope.

**Request status:** Approved by the maintainer. Offers and reports belong on [RCDS issue #21](https://github.com/cdcavell/RCDS/issues/21); the organization discussion that first carried this request was deleted on December 30, 2026. This page invites review of a public repository outside the AsiBackbone organization; publishing the request in Learning does not endorse the research result or describe it as verified.

**Broader request:** RCDS-006 and RCDS-003 are now also open for independent review. [Can You Independently Check a Mathematical Claim? An Open Call for RCDS Review](../articles/2026/rcds-independent-mathematical-review.md) covers all three investigations; this page remains the RCDS-005 request and its pinned snapshot is unchanged.

**Project:** [cdcavell/RCDS on GitHub](https://github.com/cdcavell/RCDS) · [RCDS project site](https://cdcavell.github.io/RCDS/)

## What RCDS-005 Is

[RCDS](https://github.com/cdcavell/RCDS) is an open mathematical and computational research laboratory concerned with recursive structures, causality, differentiability, structural invariance, observational horizons, and relational time. The repository treats connections among those topics as research motivations rather than established results. RCDS-005, **Ordered Hilbert-space unfolding**, was the first bounded investigation and served as a gatekeeper at the review snapshot below. It remains open for independent review, but the [maintainer decision recorded on December 15, 2026](https://github.com/cdcavell/RCDS/blob/b3888e3579cf18a0f4431249deea59cbf2dccf61/RESEARCH_STATUS.md#current-priority) allows bounded work on other investigations to proceed separately. The recorded outcomes and evidence status below describe the earlier snapshot, not the current state of the wider programme.

RCDS-005 asks whether separating the even and odd coordinates of a real square-summable sequence gives a smooth order isomorphism, which parts of that answer depend on the chosen norm and order, and what finite computation can and cannot test.

Let

$$
\ell^2=\left\{x=(x_n)_{n\in\mathbb N}:\sum_{n=0}^{\infty}x_n^2<\infty\right\}.
$$

The unfolding map is

$$
u\colon\ell^2\longrightarrow\ell^2\times\ell^2,
\qquad
u(x)=\bigl((x_0,x_2,x_4,\ldots),(x_1,x_3,x_5,\ldots)\bigr).
$$

Its proposed inverse interleaves two sequences:

$$
J(y,z)_{2k}=y_k,
\qquad
J(y,z)_{2k+1}=z_k.
$$

The primary product norm is the Hilbert direct-sum norm

$$
\|(y,z)\|=\sqrt{\|y\|^2+\|z\|^2}.
$$

The investigation compares two order choices. Under the **coordinatewise order**, sequences are compared at every coordinate and pairs use the product order. Under the **lexicographic order**, the first differing coordinate decides the sequence comparison and the first factor is compared before the second. RCDS-005 also compares finite coordinate projections with the identity observation and with the complete family of coordinate observations. That comparison is purely set-theoretic: recovery means that one observation factors through another, without a claim of continuity, computability, numerical stability, or physical observability.

## What the Fixed Record Currently Says

The table below summarizes the claims recorded at the immutable review snapshot. These are review targets, not Learning-endorsed conclusions.

| Obligation | Recorded outcome | Evidence status at the snapshot |
| --- | --- | --- |
| **P1 — square summability** | The even and odd subsequences of every $x\in\ell^2$ are again in $\ell^2$. | Argument drafted; AI-assisted maintainer review found no gap; provisional reproduction classification; no independent human check. |
| **P2 — norm preservation** | $u$ preserves the Hilbert direct-sum norm and inner product. It is not norm preserving for the named sum or maximum product norms. | Argument drafted; classified *proved, source not located*, with no originality inferred; no independent human check. |
| **P3 — inverse identities** | $J$ maps $\ell^2\times\ell^2$ into $\ell^2$, and both $J\circ u=\mathrm{id}$ and $u\circ J=\mathrm{id}$ are derived. | Argument drafted; classified *proved, source not located*, with no originality inferred; no independent human check. |
| **P4 — smoothness** | Both $u$ and $J$ are recorded as bounded linear maps and Fréchet $C^\infty$; their first derivatives are the maps themselves and all higher derivatives vanish. The result persists under the three equivalent product norms considered. | Argument drafted; provisional reproduction classification; not reviewed by a person. |
| **P5 — order** | $u$ is recorded as an order isomorphism for the coordinatewise/product orders. Explicit finite-support sequences show that it is neither order preserving nor order reflecting for the chosen lexicographic orders. | Positive argument and counterexamples drafted; positive result classified *proved, source not located*, with no originality inferred; not reviewed by a person. |
| **P6 — observations** | Every finite prefix is strictly coarser than the identity and the full coordinate family. The identity and full family are mutually recoverable; no finite coordinate subfamily recovers the whole sequence, while the complete infinite family does. | Factorizations derived from local definitions and failures shown by counterexamples; not reviewed by a person. |
| **P7 — prior art** | A bounded search located standard ingredients and related definitions, but did not locate P2, P3, or P5 stated for this particular map. | Search stopping point recorded. Absence from the checked sources is not evidence of novelty; cited locators have not been checked by a person. |

Together, the recorded P1 to P5 outcomes would make $u$ a linear isometric smooth order isomorphism for the primary norm and coordinatewise orders, while the lexicographic counterexample shows that “order isomorphism” is not independent of the chosen order. P6 is a separate statement about information carried by coordinate observations; it does not turn the Hilbert-space construction into a claim about physical observers or measurement.

The finite artifact exhaustively checks vectors in $\{-1,0,1\}^N$ for $0\le N\le6$ using exact integer comparisons. It checks finite analogues of P1 to P3, searches for the P5 lexicographic counterexamples, and checks the stated finite-observation behavior. Those runs are useful reproducibility evidence and counterexample searches, but passing them cannot establish an infinite-dimensional theorem.

The authoritative details—including definitions, proofs, source notes, classifications, counterexamples, limitations, and revision history—remain in the [RCDS-005 investigation record](https://github.com/cdcavell/RCDS/blob/c8e53ee7387fb45f22d7a54c2587392ee6c02baf/docs/investigations/RCDS-005.md). The wider project context and current status are maintained in the [RCDS repository](https://github.com/cdcavell/RCDS).

## Why Independent Review Is Still Needed

Those materials have been drafted with AI assistance and reviewed by the maintainer who owns the repository. That work can improve the record, but it is not independent scrutiny. [RCDS issue #21](https://github.com/cdcavell/RCDS/issues/21) therefore remains open until a reviewer who did not produce the argument reports a bounded, technically informed review.

The request is split so that no reviewer needs to claim expertise over the whole record.

## Review the Fixed Snapshot

Use RCDS `main` commit [`c8e53ee7387fb45f22d7a54c2587392ee6c02baf`](https://github.com/cdcavell/RCDS/tree/c8e53ee7387fb45f22d7a54c2587392ee6c02baf). Naming the commit prevents a later correction from silently changing the material that a reviewer says they checked.

- [RCDS-005 investigation record](https://github.com/cdcavell/RCDS/blob/c8e53ee7387fb45f22d7a54c2587392ee6c02baf/docs/investigations/RCDS-005.md)
- [Research methodology and claim classifications](https://github.com/cdcavell/RCDS/blob/c8e53ee7387fb45f22d7a54c2587392ee6c02baf/docs/research-methodology.md)
- [Finite computational artifact](https://github.com/cdcavell/RCDS/blob/c8e53ee7387fb45f22d7a54c2587392ee6c02baf/docs/investigations/RCDS-005-finite-checks.py)
- [Independent-review tracking issue](https://github.com/cdcavell/RCDS/issues/21)

## Choose One Bounded Scope

| Scope | What to check | Useful background |
| --- | --- | --- |
| **A — Definitions and P1 to P3** | The fixed conventions, square summability of the split subsequences, norm preservation for the Hilbert direct-sum norm, and both inverse identities. Look for hidden assumptions, circularity, or convergence gaps. | Hilbert spaces and infinite series |
| **B — P4 and P5** | Completeness of the two-summand product, equivalence of the named product norms, the Fréchet-smoothness argument, coordinatewise order preservation and reflection, and both lexicographic counterexamples. | Banach-space calculus and order theory |
| **C — P6 and the finite artifact** | The observation preorder, factorization witnesses, finite-coordinate collisions, mutual recovery statements, exhaustive counts, exact-integer comparisons, and finite/infinite boundary. | Set-theoretic maps and reproducible computation |
| **D — Research-record integrity** | Claim classes, source status, AI assistance, limitations, superseded entries, and review labels. Look for wording that overstates novelty, verification, independence, physical interpretation, or finite computation. | Research documentation, attribution, or reproducibility |

Checking a cited source locator is valuable, but report it separately from checking the derivation that uses it. A correct page reference does not prove the specialization, and a sound self-contained argument does not establish that the result is new.

## Report What You Actually Checked

A useful review response states:

1. the exact section or obligation reviewed;
2. the reviewer's GitHub identity and whether they contributed to that argument;
3. the review type, such as technically informed external review;
4. the sources, calculations, or tools checked independently;
5. findings, or that no issue was found within the stated scope; and
6. limitations and parts not checked.

Do not call the response formal peer review unless it followed a formal process. Do not broaden a clean result from one scope into verification of the whole investigation.

Post an offer, review summary, or concrete finding in [RCDS issue #21](https://github.com/cdcavell/RCDS/issues/21) so the authoritative investigation record can add the outcome and preserve any correction rather than silently rewriting history.

## Boundaries

- No novelty claim is being made.
- Passing finite checks never proves an infinite-dimensional statement.
- The observation comparison is set-theoretic. It does not establish physical observability, computability, numerical stability, resource cost, or finite-precision recovery.
- AI-assisted review and maintainer self-review remain useful, but neither satisfies the independent-review requirement.
- Learning hosts this request as a community invitation. It does not take ownership of RCDS, certify the result, or create an AsiBackbone implementation dependency.

Independent review is not a badge added after a proof is written. It is a separate, scoped claim about who checked what. The smallest honest review is therefore not “looks good”; it is a report whose subject, reviewer, method, outcome, and limits another reader can identify.

---

**AI assistance:** OpenAI Codex drafted this page and its publication metadata at Christopher D. Cavell's request after he approved the original request. Anthropic Claude updated the reporting route on December 30, 2026. Cavell remains responsible for review and publication. Drafting this request is not independent review of RCDS-005.

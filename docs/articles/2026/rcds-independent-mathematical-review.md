---
title: "Can You Independently Check a Mathematical Claim? An Open Call for RCDS Review"
description: "Choose one bounded RCDS mathematical review scope, check its arguments and sources, and report exactly what you verified and what remains unresolved."
author: Christopher D. Cavell
published: "2026-12-16"
summary: "Three RCDS investigations have public mathematical drafts and reproducible computational examples but remain open for independent human review. This invitation explains the distinction between proof, finite checks, and independent scrutiny; provides fixed review records for RCDS-005, RCDS-006, and RCDS-003; and gives volunteers a practical way to review one bounded scope and report findings, corrections, or counterexamples."
feed: true
x_post: "Seeking independent human review of RCDS-005 (Hilbert-space unfolding), RCDS-006 (joint linear observations), and RCDS-003 (endofunctor fixed points). Choose one."
x_hashtags:
  - DotNet
---

# Can You Independently Check a Mathematical Claim? An Open Call for RCDS Review

**Learning objective:** Distinguish a mathematical argument, a finite computational check, and independent human review, then document a bounded review with traceable evidence and limitations.

**Pattern classification:** General learning material

**Difficulty:** Advanced (mathematical scopes); intermediate (research-record and reproducibility scopes)

**Prerequisites:** The mathematical background depends on the scope selected. Familiarity with mathematical proof checking, functional analysis, linear algebra, category theory, or reproducible research may be useful. No prior knowledge of RCDS, AsiBackbone packages, or the Learning curriculum is required.

**Publication type:** Community review request

**Request status:** Approved for publication by the maintainer, as recorded in [Learning issue #578](https://github.com/AsiBackbone/Learning/issues/578#issuecomment-7783855821). This page invites review of a public repository outside the AsiBackbone organization; publishing the request in Learning does not endorse any research result or describe it as verified. The earlier, narrower [RCDS-005 review request](../../getting-started/rcds-005-independent-review-request.md) retains its original URL and pinned review snapshot.

**By:** Christopher D. Cavell · [ORCID 0009-0002-2113-0245](https://orcid.org/0009-0002-2113-0245)

## A passing test is not an independent review

A proof draft can be internally consistent. A computational example can pass every test. A cited source can be correctly identified. Each is valuable evidence, but none automatically answers a different question: has someone who did not produce the argument independently checked it?

This distinction matters in software engineering as well as mathematics. A green build establishes the checks that ran successfully, not every property a system might claim. A reproducible finite computation establishes evidence about the cases it evaluates, not an unrestricted theorem. Independent review is a separate, scoped claim about who examined what, how they checked it, and what they concluded.

The [Recursive Causal Differentiable Structure (RCDS)](https://github.com/cdcavell/RCDS) project is an open mathematical and computational research laboratory exploring recursive structures, causal morphisms, differentiability, structural invariance, observation, and relational time. Those broader connections are research motivations, not established conclusions.

Three bounded investigations now have draft mathematical arguments, documented limitations, and finite C# computational illustrations. Their independent human mathematical reviews remain open. This is an invitation to assess those arguments critically, not to validate a proposed theory or endorse the project.

## Three investigations available for review

Reviewers may choose a single proof obligation, one bounded scope, or an entire investigation. No reviewer is expected to cover all three disciplines.

| Investigation | Relevant background | Review tracking issue |
| --- | --- | --- |
| RCDS-005 — Ordered Hilbert-space unfolding | Functional analysis, Hilbert spaces, order theory | [#21](https://github.com/cdcavell/RCDS/issues/21) |
| RCDS-006 — Observation and horizons | Finite-dimensional linear algebra, lattice theory | [#89](https://github.com/cdcavell/RCDS/issues/89) |
| RCDS-003 — Endofunctor fixed points | Category theory, algebras, coalgebras | [#104](https://github.com/cdcavell/RCDS/issues/104) |

The review targets below describe the claims under examination; they are not independently verified findings or claims endorsed by Learning.

### RCDS-005 — Ordered Hilbert-space unfolding

Given a real square-summable sequence, separate its even and odd coordinates and recompose the original sequence by interleaving the two components. The proposed map is

$$
u\colon \ell^2\longrightarrow\ell^2\times\ell^2,\qquad
u(x)=\bigl((x_{2k})_{k\ge 0},(x_{2k+1})_{k\ge 0}\bigr).
$$

The investigation examines which properties this map preserves under explicitly chosen mathematical structures. It compares coordinatewise and lexicographic orders, and separately considers the information preserved by coordinate observations.

| Scope | What to examine |
| --- | --- |
| A — P1–P3 | Square summability, norm preservation for the chosen Hilbert direct-sum norm, and both inverse identities. |
| B — P4–P5 | Fréchet smoothness, coordinatewise order preservation and reflection, and the lexicographic counterexamples. |
| C — P6 and finite computational checks | Recovery and loss of coordinate distinctions, factorization witnesses, finite examples, and the finite/infinite boundary. |
| D — P7 and research-record integrity | Prior literature, exact locators, claim classifications, limitations, and attribution. |

The order depends on a declared mathematical convention. The observation comparison is about set-theoretic recovery, not physical observation, causality, or an empirical horizon.

- [Fixed RCDS-005 review record](https://github.com/cdcavell/RCDS/blob/b3888e3579cf18a0f4431249deea59cbf2dccf61/docs/investigations/RCDS-005.md)
- [Current RCDS-005 record](https://github.com/cdcavell/RCDS/blob/main/docs/investigations/RCDS-005.md)
- [Review issue #21](https://github.com/cdcavell/RCDS/issues/21)

### RCDS-006 — Observation and horizons

Can a collection of linear observations collectively distinguish states even when individual observations cannot? In a real finite-dimensional vector space $V$ of dimension $n$, consider an indexed family of linear maps $T_i:V\to W_i$ and the common kernel

$$
K_I=\bigcap_{i\in I}\ker T_i.
$$

The bounded draft investigates the joint map and whether some finite original-index subfamily $J\subseteq I$ preserves the full common kernel, with the proposed bound

$$
K_J=K_I,\qquad |J|\le n-\dim K_I.
$$

Preserving the distinctions made by the full family is not the same as distinguishing every possible pair of states: that stronger property requires the common kernel to be zero. The finite-dimensional hypothesis, arbitrary index family, and degenerate cases are part of the review.

| Scope | What to examine |
| --- | --- |
| A — P1 | Product linearity, common-kernel characterization, joint injectivity, and empty-family conventions. |
| B — P2 | Strict dimension decrease, finite termination, the proposed dimension bound, and preservation of original indices. |
| C — P3 and exact cases | Complementary individually non-injective observations, redundant families, sharpness examples, and the infinite-dimensional boundary. |
| D — Sources and integrity | Source mapping, provisional reproduction classifications, limitations, and absence of novelty or physical interpretation claims. |

The audit of finite C# checks includes exact rank certificates and common-kernel checks. Those remain computational evidence rather than a proof or a substitute for independent human scrutiny.

- [Fixed RCDS-006 review record](https://github.com/cdcavell/RCDS/blob/b3888e3579cf18a0f4431249deea59cbf2dccf61/docs/investigations/RCDS-006.md)
- [Current RCDS-006 record](https://github.com/cdcavell/RCDS/blob/main/docs/investigations/RCDS-006.md)
- [Review issue #89](https://github.com/cdcavell/RCDS/issues/89)

### RCDS-003 — Endofunctor fixed points

In the category of sets and functions, the draft studies the product endofunctor

$$
P(X)=X\times X,\qquad P(f)=f\times f.
$$

Its bounded reproduction distinguishes arbitrary fixed points from initial algebras, terminal coalgebras, and canonical fixed points under the investigation's explicitly adopted convention. It examines finite carriers and a Cantor-pairing construction on the natural numbers without inferring universal properties from finite enumeration.

| Scope | What to examine |
| --- | --- |
| A — Categories and functor (P1) | Object and morphism classes, identity and composition preservation, product action, and admissible inverses. |
| B — Fixed points and structured maps (P2–P6) | Initial algebra, terminal coalgebra, finite fixed points, the countable fixed-point witness, and the adopted canonical-fixed-point convention. |
| C — Reproduction and counterexamples | Reconstruct relevant arguments independently, inspect the pairing convention, witness morphisms, edge cases, and failed approach. |
| D — Sources and integrity | Check source locators, classifications, limitations, and absence of unsupported novelty, physical, or temporal claims. |

An isomorphism to one's image under $P$ does not automatically establish an initial or terminal universal property. The recorded arguments, not the finite explorer, are the objects of mathematical review.

- [Fixed RCDS-003 review record](https://github.com/cdcavell/RCDS/blob/b3888e3579cf18a0f4431249deea59cbf2dccf61/docs/investigations/RCDS-003.md)
- [Current RCDS-003 record](https://github.com/cdcavell/RCDS/blob/main/docs/investigations/RCDS-003.md)
- [Review issue #104](https://github.com/cdcavell/RCDS/issues/104)

## How to participate

1. Choose an investigation and a scope you are qualified to assess.
2. Read the [fixed release-preparation snapshot at commit `b3888e3`](https://github.com/cdcavell/RCDS/tree/b3888e3579cf18a0f4431249deea59cbf2dccf61), associated with `v0.0.0-alpha-4`, or the current record if subsequent corrections are relevant. Always specify the exact commit you actually reviewed. Earlier review records name investigation-specific snapshots: the [RCDS-005 request](../../getting-started/rcds-005-independent-review-request.md) pins commit `c8e53ee` for RCDS-005, and [RCDS-006 issue #89](https://github.com/cdcavell/RCDS/issues/89) names commit `65f81dc` for RCDS-006. These are valid historical review subjects for their respective investigations; a report must not imply that it covers later revisions or investigations absent from that snapshot.
3. Reconstruct the argument, check assumptions and source locators, or reproduce finite checks as applicable. Describe exactly what was checked.
4. Post the review report or a link to it in the corresponding RCDS tracking issue. Please identify the outcome and limitations, not just whether the text looks plausible.

If you prefer to begin by discussing a potential scope, ask in the tracking issue for that investigation; for RCDS-005 that is [RCDS issue #21](https://github.com/cdcavell/RCDS/issues/21). The [original RCDS-005 review invitation](../../getting-started/rcds-005-independent-review-request.md) gives its scopes and context. The three RCDS issues remain the execution records for their respective independent reviews.

### Suggested review report

```text
Investigation / issue:
Reviewer (name or stable public identifier):
Relevant mathematical or research background:
Independence from production of the argument:
Review date and exact commit:
Scope and proof obligations examined:
Sources and precise locators independently checked:
Computational checks, if any:
Outcome per obligation:
  supported as written / supported with correction / unresolved / refuted
Reasoning, counterexample, correction, or reference:
Parts not examined and limitations:
AI assistance used, if any:
Follow-up or independent recheck needed:
```

A review may support, qualify, or refute a result. Negative findings, counterexamples, corrected proofs, unresolved limitations, and accurately scoped positive assessments are all useful outcomes. A review of one part does not establish correctness of the entire record. Partial contributions are welcome; the corresponding RCDS tracking issue defines the independent coverage required for closure, and must remain open if that coverage is incomplete.

Review reports and any resulting corrections should be linked from the authoritative investigation records, preserving the original arguments and their revision history. Substantive corrections may require further independent scrutiny.

## Explore the computational examples locally

The project provides a local C# Interactive Laboratory for all three investigations. It can help a reviewer inspect finite inputs, outputs, edge cases, and reproducibility details without requiring installation of any AsiBackbone package.

To reproduce the common three-investigation snapshot, start with a fresh clone of [cdcavell/RCDS](https://github.com/cdcavell/RCDS) and install the SDK specified in that checkout's `global.json`. The following commands select the immutable review commit before running the laboratory:

```powershell
git clone https://github.com/cdcavell/RCDS.git
cd RCDS
git switch --detach b3888e3579cf18a0f4431249deea59cbf2dccf61
dotnet restore --locked-mode
dotnet run --project src/RCDS.Web --launch-profile https
```

Open `https://localhost:7209/Laboratory` using the shipped HTTPS development launch profile. If the browser rejects the local certificate, trust the ASP.NET Core development certificate with `dotnet dev-certs https --trust`, or run `dotnet run --project src/RCDS.Web --launch-profile http` and open `http://localhost:5195/Laboratory`. No laboratory sign-in is required. Use nonsensitive example inputs; query values can appear in browser history or logs. The [project website laboratory section](https://cdcavell.github.io/RCDS/#laboratory) and [software laboratory documentation](https://github.com/cdcavell/RCDS/blob/main/docs/software-laboratory.md) describe the bounds and limits. GitHub Pages hosts documentation, not the interactive ASP.NET Core calculators.

If you use another checkout, record the actual commit alongside the computational results. Earlier snapshots may not contain all three explorers. Running finite checks is optional for a reviewer examining a mathematical proof. Successful computation does not prove an infinite-dimensional statement or a universal property.

## What this invitation does not claim

- RCDS does not currently claim an independently validated mathematical finding, original theorem, established physical theory, or empirical prediction.
- AI-assisted drafting and review, maintainer self-review, source-locator verification, and passing software checks are not substitutes for review by a technically informed person who did not produce the argument.
- Independent technical review should not be called formal peer review unless a formal process actually took place.
- A failure to locate a result in a bounded literature search is not evidence of mathematical novelty.
- Learning presents this as a community review invitation for an external research repository. It does not endorse, certify, own, or validate RCDS, and no AsiBackbone implementation dependency is created.

The aim is not to collect approval or agreement. It is to make independent scrutiny precise, reproducible, and traceable. Asking another person to check one well-defined argument is more useful than asking them whether an entire research programme is correct.

## Project resources

- [RCDS repository](https://github.com/cdcavell/RCDS)
- [RCDS project website](https://cdcavell.github.io/RCDS/)
- [Research status and investigation register](https://github.com/cdcavell/RCDS/blob/main/RESEARCH_STATUS.md)
- [Research methodology, traceability, and claim classifications](https://github.com/cdcavell/RCDS/blob/main/docs/research-methodology.md)
- [Attribution and AI-assistance policy](https://github.com/cdcavell/RCDS/blob/main/docs/attribution-policy.md)
- [RCDS release v0.0.0-alpha-4](https://github.com/cdcavell/RCDS/releases/tag/v0.0.0-alpha-4)
- [Earlier RCDS-005 community review request](../../getting-started/rcds-005-independent-review-request.md)

Thank you for considering an independent contribution. A careful correction is just as valuable as a confirmation.

---

**AI assistance:** Prepared with OpenAI ChatGPT assistance at Christopher D. Cavell's request; Anthropic Claude checked its links and RCDS references against the cited commit and prepared it for publication; OpenAI ChatGPT then reviewed the proposed publication and clarified its approval, review-snapshot, and reproduction guidance. Anthropic Claude updated the reporting route on December 30, 2026. The maintainer is responsible for review and publication. The drafting of this invitation is not an independent mathematical review of any RCDS investigation.

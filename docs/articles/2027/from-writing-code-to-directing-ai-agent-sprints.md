---
title: "From Writing Code to Directing AI Agent Sprints: What Stays the Developer's Job?"
description: AI agents can write more of the code. See what an agent-directed sprint looks like, what the evidence supports, and which decisions stay with people.
author: Christopher D. Cavell
published: "2027-01-01"
summary: Writing code may stop being the main way many developers deliver value, without developers ceasing to write it. This article follows one small feature through a sprint in which AI agents propose the code, tests, and release note while named people decide what is accepted and deployed. It separates agile from Scrum and the Scrum Master from the person directing agents, labels what is observed, forecast, and speculative, and sets out three scenarios through 2029 with their prerequisites and counterexamples.
feed: true
x_post: When agents can write the code, the harder work is defining it, verifying it, and accepting it.
x_hashtags:
  - DotNet
  - AIGovernance
x_question: Which decisions would you never hand to an agent?
---

# From Writing Code to Directing AI Agent Sprints: What Stays the Developer's Job?

**Pattern classification:** General learning material

**Difficulty:** Beginner to intermediate

**Prerequisites:** None. One section shows a few lines of C#, and the text explains what they do. No AsiBackbone package or prior Learning material is required.

**Time frame:** "Near term" means one to three years from publication, so roughly through the end of 2029.

**Sample scope:** The team, the tool library, and the sprint are fictional. The workflow illustrates where decisions sit. It is not a proven production process, and no agent was run to produce it. The C# example was written for this article to contain a specific mistake; it is not a record of an agent's failure.

**Verification:** The code in the [appendix](#appendix-complete-code) was compiled and run on January 1, 2027, and all eleven test cases passed on three consecutive runs. These are the article's own results, and the appendix has what you need to repeat them. The arXiv papers were read directly on the same date. The other sources were read through a summarizing tool that sometimes used a stored copy; the oldest copies, of GitHub's pages about Copilot, were retrieved in December 2026. Products in this area change quickly, so check the current documentation before relying on a described behavior.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Linked studies, documentation, and packages remain under their own terms. The [authorship disclosure](#authorship-and-review-disclosure) explains how AI was used.

**What this article covers:** a sprint in which agents do most of the typing; what changes and what does not; where the Scrum Master comparison works and where it breaks; which decisions stay with people; safeguards and failure modes; three near-term scenarios; and what this means for skills and for junior developers.

---

## A Sprint Where Nobody Types Much

It is Monday at a small community tool library. Members reserve ladders and drills online, and they want to be able to cancel. Noor, a developer, does not open an editor. They write down the outcome, the conditions it must meet, and what must not change. Then Noor starts two AI coding agents, and a colleague, Sam, starts a third to write tests.

By lunchtime, one agent has proposed a plan and opened a pull request with a new endpoint. Another has added the button to the member screen. A third has written tests. Every check is green. Each agent has asked for review.

Nothing has shipped. The agents have produced proposals, and someone still has to decide whether those proposals are right, whether they belong together, and whether members should see them.

So what is Noor's job now? It is tempting to answer "Scrum Master for a team of agents," or "nothing, soon." This article argues for a narrower answer:

> **Developers may not stop writing code, but writing it may stop being their primary responsibility. The work that grows is defining intent, setting boundaries, coordinating agents, verifying results, and staying accountable for what is accepted.**

The question underneath is what happens to software development when producing code is no longer the hardest part of building software.

### How to read the claims

Predictions about AI are easy to mistake for facts, so this article labels the ones that matter:

- **Observed:** reported by a dated study or survey, or described in a vendor's documentation. These are not equal. Documentation shows what a product is meant to do, not how well it works for you. The [evidence table](#what-the-evidence-says) lists each study and its limits.
- **Forecast:** a reasonable extrapolation that could turn out wrong.
- **Speculation:** possible, with little evidence either way.

Everything else, including advice, is the author's interpretation.

---

## What Changes and What Does Not

**Observed:** the shift in who types the code is already under way. In JetBrains' 2026 survey of more than 15,000 professional developers, respondents estimated on average that about 47% of the previous month's work code was fully generated by agents. The averages hide a wide spread. About 31% of respondents fell into a group that delegated most of their code, and about 23% into a group that still wrote most of it by hand. These are people's own estimates, collected as ranges and averaged from the midpoint of each range. They do not measure code in repositories, and they do not show how much responsibility has moved along with the typing. The midpoints are also why the survey's averages for generated, assisted, and manual code add up to more than 100%.

Typing was only ever one part of the work. Here is how the other parts fare:

| Activity | When developers write most of the code | When agents write most of the code |
| --- | --- | --- |
| Specification | Gaps are often found and filled while coding | Gaps are filled by the agent, often silently, so they must be found earlier or in review |
| Breaking work down | Sized for a person's day | Sized for what one person can review with care |
| Context | Lives partly in the developer's head | Must be written down where an agent can use it |
| Implementation | The largest visible effort | Cheaper to produce, and easier to produce too much of |
| Testing | Often written by the person who wrote the code | Easy to generate; the hard part is knowing whether the tests ask the right questions |
| Integration | Conflicts between people | The same conflicts, arriving faster |
| Debugging | Starts from a mental model built while writing | May start from code that nobody on the team has read closely |
| Threat modeling | A human responsibility | The same, with the agents and their permissions added to the model |
| Operational accountability | A named person or team | Unchanged |

The last row matters most. An agent cannot be called to explain a decision to an affected member, accept a business risk, or answer for an outage. Delegating the work does not delegate that.

---

## One Feature, From Backlog to Deployment

Noor works with Sam, who is also a developer, and Ellis, who is the product owner. This is their sprint, with the decision points marked.

### Refine the backlog

Ellis and Noor write four items:

| Item | Prepared by | Accountable person |
| --- | --- | --- |
| 1. Cancel endpoint: "A signed-in member can cancel a reservation before pickup." | Agent A | Noor |
| 2. Cancel button on the member screen, using the contract from item 1 | Agent B | Noor |
| 3. Acceptance tests, written from the criteria without reading the code for item 1 | Agent C | Sam |
| 4. Release note and help text | Agent C, after item 3 | Ellis |

A fifth question is not delegated at all: should staff be able to cancel for a member who phones in? That is a product decision. Ellis decides to leave it out and records it as a non-goal.

Item 1 also carries constraints: no new packages, no database schema changes, no edits to sign-in code or deployment files, and stop and ask if a criterion cannot be met within those limits.

### Let agents work in isolation

Each agent works on its own branch in a disposable environment. None of them has production credentials, and none can merge. Agent A proposes a plan first. Noor reads it before any code is written, because a wrong plan is cheaper to fix than a wrong pull request.

### Review the proposal, not the green check

Agent A's pull request contains this endpoint:

```csharp
app.MapPost("/reservations/{id:int}/cancel",
    (int id, ReservationStore store) => ToResponse(store.Cancel(id)))
    .RequireAuthorization();
```

It comes with four tests. A visitor who is not signed in is refused. A member can cancel a reservation. A reservation that has already been picked up is refused. An unknown reservation returns "not found." All four pass.

Agent C's separate tests pass as well.

Sam asks one question: *whose* reservation? The endpoint checks that somebody is signed in, and then cancels whatever reservation number it receives. Ana can cancel Ben's ladder by changing a number in the request.

This is a well-known kind of flaw. Signing in proves who someone is. It does not give them access to every record whose number they can type. OWASP calls it [broken object level authorization](https://owasp.org/API-Security/editions/2023/en/0xa1-broken-object-level-authorization/) and lists it first among its 2023 API security risks.

Agent C did not catch this, even though it never saw Agent A's code. Both agents started from the same sentence, "a signed-in member can cancel a reservation," and the sentence has the gap. Writing tests separately protects against a mistake in the code. It does not protect against a mistake in the shared instructions.

### Fix the intent first, then the code

Ellis confirms what was meant, and the criterion becomes: "A signed-in member can cancel **their own** reservation before pickup. Another member's reservation is reported as not found and does not change."

Agent C adds a test for the new criterion. It fails against the first proposal, as it should. Agent A then revises the endpoint so that the owner is part of the lookup:

```csharp
app.MapPost("/reservations/{id:int}/cancel",
    (int id, ClaimsPrincipal user, ReservationStore store) =>
        user.FindFirstValue(ClaimTypes.NameIdentifier) is { Length: > 0 } memberId
            ? ToResponse(store.CancelOwned(id, memberId))
            : Results.Forbid())
    .RequireAuthorization();
```

The appendix runs both versions. The first passes its own four tests and lets Ana cancel Ben's reservation. The second passes the same four and refuses, and the test also checks that Ben's reservation is unchanged rather than trusting the response alone. Reporting "not found" instead of "forbidden" is deliberate: it does not confirm to Ana that the reservation exists.

The ownership check is necessary, but it is not a complete production design. It is only as good as the sign-in system that supplies the member's identity. In a real application the check also belongs in the same database operation as the update, so that nothing can change between the two.

### Integrate, deploy, and look back

Each item gets a reviewer who did not direct it. Noor directed the endpoint and the button, so Sam reviews those. Sam directed Agent C, which wrote the tests and the release note, so Noor reviews the tests and Ellis reviews the note.

The team does not rely on good manners for this. They set up their repository so that a merge is blocked until a person who did not request the work has approved it, and so that a deployment needs its own approval from someone other than the person who starts it. Not every platform can enforce both rules directly. An ordinary "one approval required" setting may not know who directed an agent, so a team may need an extra automated check. A written rule helps too, but it only sets an expectation; it cannot stop a merge.

With the approvals in place, Noor merges the items in order, runs the full test suite on the combined result, and asks to deploy with a rollback ready. Sam gives the deployment approval, and Noor carries it out. Afterward, Noor watches the error rate and the first real cancellations.

In the retrospective, the team does not ask how many lines the agents produced. It asks why the gap got as far as review, and adds a standing question to its item template: *whose data is this, and who else could reach it?*

### Who decided what

| Step | Agents may | People decide |
| --- | --- | --- |
| Refinement | Suggest criteria, edge cases, and questions | Ellis: the outcome, the priority, and the non-goals |
| Planning | Propose a plan and a breakdown | Noor: the approach, the constraints, and each agent's permissions |
| Implementation | Edit their own branch and run tests | Noor: whether to change scope when an agent is blocked |
| Review | Comment, explain, and point to evidence | Sam: the endpoint and button. Noor: the tests. Ellis: the release note |
| Integration | Propose conflict resolutions | Noor: what is merged, and in what order |
| Deployment | Prepare the release note and the rollback steps | Noor: when to ask for the release. Sam: whether it goes live |
| Retrospective | Summarize what happened | The team: what to change next time |

The middle column can grow as tools improve. In this walkthrough the approval boundary is explicit: no cell in that column includes accepting a change, merging it, or releasing it. [Scenario C](#c-highly-agent-directed-delivery-for-well-bounded-work) looks at when a team might move that boundary.

---

## Agile, Scrum, and Who Noor Is

"Developers will become Scrum Masters for AI agents" is a memorable line, and it is half right. To see which half, separate four things that are often blurred.

**Agile** is a family of values and practices. The [2001 manifesto](https://agilemanifesto.org/) favors people and interactions, working software, customer collaboration, and responding to change. No roles or meetings are required.

**Scrum** is one specific framework, defined by the [Scrum Guide](https://scrumguides.org/scrum-guide) (the November 2020 edition is used here). It has three accountabilities, a fixed set of events, and Sprints of one month or less. Using only parts of it is possible, but the guide says the result is not Scrum.

**An "agent sprint"** is an informal phrase for a short, bounded round of agent work. It may take an hour. It is not a Sprint in the guide's sense unless the rest of Scrum is there too.

**Engineering lead** and **architect** are job titles that each organization defines. The Scrum Guide does not use them.

| Role | Accountable for | What Noor does that resembles it | Where the comparison breaks |
| --- | --- | --- | --- |
| Scrum Master | Scrum being understood and practiced, and the team's effectiveness | Removes blockers, improves the process after each round | A Scrum Master coaches people who manage their own work. They do not assign tasks or accept code |
| Product Owner | The value of the product and the order of the backlog | Writes items and criteria with Ellis | Noor does not decide what members need most |
| Developer, in Scrum | The Sprint plan, quality through the Definition of Done, and daily adaptation | Almost everything in the walkthrough | Little. The guide leaves *how* to the Developers, and directing agents is a "how" |
| Engineering lead or architect | Usually technical direction, design boundaries, and delivery risk | Sets constraints, divides work, judges tradeoffs | A lead also develops people, and agents are not people to develop |
| Reviewer | An independent judgment on a change | Reads what the agents produce | Noor shaped the work, so someone else should approve it |

In Scrum's own terms, Noor is still a Developer who uses powerful tools. In everyday terms, the new part of the job is closest to an engineering lead's. Agents do not fill any Scrum role: the guide describes a team of people, and adding an agent does not change which of them is accountable.

### Will agile become more common?

Short cycles, small changes, and frequent feedback suit work in which producing a draft is cheap and being wrong is easy.

**Forecast:** teams that direct agents will lean on those habits more, whatever they call them. **Speculation:** this may or may not increase formal Scrum adoption. A two-week timebox fits awkwardly around work that takes an hour, and some teams may move toward continuous flow instead. This article found no evidence that settles it.

Faster code also does not mean better discovery. If members wanted a way to *extend* reservations rather than cancel them, the sprint above delivered the wrong feature efficiently. Agents can summarize feedback and draft prototypes. They do not relieve anyone of talking to members.

---

## What the Evidence Says

The research is recent, mixed, and partly out of date on arrival, because the tools change faster than studies are published. Several of the sources are preprints or research notes, not peer-reviewed journal articles. These are the findings this article relies on.

| Source | What it reports | What it does not show |
| --- | --- | --- |
| JetBrains, [developer survey analysis](https://blog.jetbrains.com/research/2026/08/how-much-code-do-developers-really-let-agents-write/) (August 26, 2026) | Developers estimated that about 47% of last month's work code was fully agent-generated | Measured output, quality, or how the code was reviewed |
| METR, [randomized trial](https://arxiv.org/abs/2507.09089) (July 2025) | 16 experienced open-source developers took 19% *longer* with early-2025 AI tools, while believing they were faster | Results for other developers, other projects, or later tools |
| METR, [follow-up](https://metr.org/blog/2026-02-24-uplift-update/) (February 24, 2026) | Later data leaned toward a speedup, but the estimates included zero. Many developers would not do tasks without AI, which skewed the sample | A reliable figure. The authors call the data only very weak evidence for how much the speedup has grown, although they think it probably has. They are redesigning the study |
| METR, [maintainer review study](https://metr.org/notes/2026-03-10-many-swe-bench-passing-prs-would-not-be-merged-into-main/) (March 10, 2026) | Maintainers would not merge roughly half of the AI changes that had passed a benchmark's automated tests | A fixed limit on agents. The study used four maintainers and three Python projects. Agents had one attempt and no feedback, and newer models were not tested |
| DORA, [2025 report](https://services.google.com/fh/files/misc/2025_state_of_ai_assisted_software_development.pdf) (September 2025) | AI adoption was associated with higher delivery throughput *and* higher delivery instability | That AI adoption caused either one. These are associations in survey data |
| He and colleagues, [Cursor adoption study](https://arxiv.org/abs/2511.04427) (November 2025, revised January 2026) | Open-source projects gained speed for a while, and a lasting rise in code complexity and analysis warnings | Results for other tools or for private codebases. It compared projects that chose to adopt the tool with similar ones that did not |
| Mazloomzadeh and colleagues, [agent pull request study](https://arxiv.org/abs/2607.21832) (July 23, 2026) | Estimated merge rates ranged from 43% to 84% depending on the agent, and merged agent changes had defect measures broadly comparable to merged human changes | Which agent is best, or how defective rejected changes were. It covers popular Python projects only, some agents appeared in far fewer projects than others, and the data stops in November 2025 |
| Siddiq and colleagues, [security pull request study](https://arxiv.org/abs/2601.00477) (January 2026, revised September 2026) | Security-related agent changes were merged less often (61.5% against 77.3%) and waited longer for review. Among changes with short or medium-length descriptions, the merge rates were not statistically distinguishable | How carefully anyone read them, or whether merged changes were safe. "Security-related" includes tests, documentation, and configuration, not only vulnerability fixes |
| Shen and Tamkin, [skill formation trial](https://arxiv.org/abs/2601.20245v3) (January 2026; version 3, November 2026) | Developers learning a new library with AI scored about 4 points lower on a 27-point quiz afterward, a gap of about 15% of the total | Long-term effects. There were 52 participants, more than half with seven or more years of experience, and two short tasks. The study comes from an AI vendor, Anthropic |

Taken together, they support a modest reading. Agents are already contributing changes that real projects accept, at rates that vary with the tool and the project. Passing tests is weaker evidence than it looks. Speed gains are plausible and hard to measure. Quality costs can arrive later than the speed does. None of these sources shows that a team can hand over delivery and walk away.

---

## What Stays With People

- **Product judgment.** Deciding what is worth building, and for whom.
- **Architecture.** Choosing which tradeoff to live with for five years. An agent can list the options but does not live with the result.
- **Security and privacy.** Deciding which risks are acceptable and who may see what.
- **Business and legal accountability.** Answering to customers, regulators, and colleagues.
- **Incident response.** Agents can search logs and suggest causes. Someone with authority decides to shut a feature off at 2 a.m.
- **Final authorization.** Accepting, merging, and releasing.

### When writing the code yourself is still better

Direct coding is often the better choice, not a failure to keep up:

- The change is small, and describing it takes longer than making it.
- You do not know what you want until you have tried it. Exploratory code is a way of thinking.
- The code is unusual, such as a new algorithm, tight performance limits, or hardware with little public documentation.
- A mistake would be severe and hard to detect, so the team needs somebody who understands every line.
- Policy, contract, or law does not allow the code or data to be sent to the model provider.
- You are trying to learn.

---

## Safeguards That Make Delegation Reasonable

A short principle covers most of this section:

> **Proposal is open. Authority is bounded.**

Agents may propose anything within their task. Authorized people, or systems those people configured, control what is accepted and executed. The boundary has to be enforced by permissions. A sentence in a prompt is a request, not a control.

Some products build part of this in. **Observed:** GitHub's [documentation for its cloud agent](https://docs.github.com/en/copilot/concepts/agents/cloud-agent/risks-and-mitigations) says that the agent can push to only one branch, cannot approve or merge a pull request, cannot mark its own draft as ready for review, and has restricted internet access. It also says that the person who asked the agent for a pull request cannot be the one who approves it. Some controls are configurable: for example, the firewall can be customized or disabled, and workflows can be allowed to run without a person's approval. Other tools differ.

Do not assume that every approval comes from a person. GitHub's separate code review feature can also approve pull requests. After a public preview, this [became generally available in October 2026](https://github.blog/changelog/2026-10-28-copilot-code-review-merge-with-confidence-with-max-and-approvals/). It is off by default. Where it is turned on, repository administrators can choose which file paths it may approve, and an approval within those paths counts toward the number the repository requires. A team that turns this on has changed who holds the authority to accept a change, so it should be a deliberate decision, limited to low-risk files. GitHub's cloud agent documentation still says that a person must review and merge that agent's draft pull requests. The pages consulted do not say how the two features interact, so check before combining them.

| Safeguard | What it limits | What it leaves open |
| --- | --- | --- |
| Least-privilege permissions | What a confused or manipulated agent can reach | Misuse of the access it does have |
| A disposable sandbox with restricted network access | Damage to other systems, and some data leaks | Bad code that leaves through the pull request |
| One branch and one pull request per task | Unreviewed changes, and mixed-up work | Conflicts between separately correct changes |
| Tests written from the criteria, and a reviewer who did not direct the work | Mistakes in one implementation | Mistakes in the criteria that everyone shares |
| No secrets in prompts, repositories, or agent environments | Credential leaks | Secrets that appear in logs or pasted errors |
| Dependency review before any new package | Invented, malicious, or abandoned packages | Flaws in packages that were approved |
| Provenance and AI-use disclosure | Confusion about where a change came from | Whether the change is any good |
| Session and audit logs | Arguments about what happened | Prevention, because a log records and does not stop anything |
| Time, token, and cost budgets | Runaway loops and surprise bills | Waste within the budget |
| A rehearsed rollback | The duration of a bad release | Effects that cannot be undone, such as sent email |
| Human approval before consequential actions | Irreversible or costly mistakes | Approvals given without reading |

Two of these deserve a comment. Dependency review matters because models can suggest packages that do not exist, and an attacker can register the invented name. A [2024 study of 16 models](https://arxiv.org/abs/2406.10279) found that, for Python and JavaScript code, at least 5.2% of the packages suggested by commercial models did not exist, on average. Current rates may differ, but checking a name is cheap.

Permissions matter because an agent reads untrusted text, such as issue comments, web pages, and logs, and that text can contain instructions. OWASP describes this as [indirect prompt injection](https://genai.owasp.org/llmrisk/llm01-prompt-injection/) and recommends least privilege and human approval for high-risk actions.

Match the process to the risk. Fixing a typo does not need eleven safeguards.

---

## How It Goes Wrong

**Plausible but wrong.** The first endpoint was tidy, tested, and unsafe. Fluent code invites less suspicion than clumsy code.

**Specification gaps.** A person who notices a gap may ask. An agent may ask, or may choose an answer and continue. If the choice is not written down, nobody learns that there was one.

**Errors that compound.** One agent's wrong assumption becomes the next agent's input. A [2025 study of agent systems](https://arxiv.org/abs/2512.08296), revised in April 2026, found that designs without a central coordinator to check results tended to spread errors more. Compared with a single agent, the best result was 81% better, on a financial analysis task that divides easily, and the worst was 70% worse, on a planning task whose steps depend on each other. Those are extremes from particular benchmarks, not typical results or software sprints, but they are a caution against assuming that more agents means more progress.

**Reviewers who share a blind spot.** Asking a second model to check the first is useful, but it is not independent in the way a second person may be. A [June 2025 study](https://arxiv.org/abs/2506.07962) of more than 350 language models looked at cases where two models were both wrong. On one multiple-choice benchmark they gave the same wrong answer about 60% of the time, when random guessing would give about 33%. That was not a code review test, but it is a reason not to count a second model as a fully independent reviewer.

**The review bottleneck.** Suppose four agents each open three pull requests a day, and a careful review takes 30 minutes. That is six hours of review, every day, for one person. Something gives, and it is usually the care. The limit on a team like Noor's is not how many agents it can start but how many changes it can understand.

**Lost context.** An agent that starts fresh does not remember why the team rejected an approach in March. Unless the reason is written down, it may be proposed again, persuasively.

**Skills that fade.** Supervising requires the ability that supervising may erode. The [junior developer section](#skills-careers-and-junior-developers) returns to this.

**Compliance limits.** Some rules require a named, qualified person to perform or approve a step, or restrict where code and data may go. Check before delegating, not after.

**Coordination cost.** Writing briefs, reading plans, and resolving conflicts is work. For a small change it can exceed the work saved.

---

## Three Near-Term Scenarios

These are **forecasts** for the period through 2029, not stages that every team passes through. One company may live in all three at once, and a team can move back. They are illustrations based on the author's judgment, not the output of a formal forecasting model.

### A. Developers still write a lot of the code, with AI help

*What it looks like:* agents draft functions, tests, and explanations. People write or closely edit most of what matters.

*Prerequisites:* few. Ordinary review and testing are enough to start.

*Most plausible for:* safety-critical or unusual systems, restricted environments, and teams that value deep familiarity with their code.

*Counterexample:* a team that spends its week on routine, well-tested changes may find this needlessly slow.

### B. Mixed teams, with agents handling routine changes

*What it looks like:* agents take dependency updates, small fixes, test additions, and well-described features. People take design, ambiguous work, and anything risky, and they review everything.

*Prerequisites:* written criteria, fast and trustworthy tests, isolated environments, enforced permissions, and enough protected review time.

*Most plausible for:* many product teams. Of the three, this is the one the author considers most likely to become common, and parts of it already exist.

*Counterexample:* a system with few tests and undocumented rules. Agents will change it quickly, and nobody will know what broke.

### C. Highly agent-directed delivery for well-bounded work

*What it looks like:* people set goals, limits, and budgets. Agents plan, implement, test, and revise, and people review evidence and exceptions instead of every line. Some low-risk changes may ship under rules that an authorized person approved in advance.

*Prerequisites:* everything in B, plus precise, checkable definitions of "correct," strong monitoring, automatic rollback, a small and reversible effect when something fails, and a named owner for the rules.

*Most plausible for:* internal tools, mechanical migrations with a known right answer, and generated clients for a stable interface.

*Counterexample:* the tool library's cancel button. It looked well bounded, and the missing word was "own." That one word was the whole authorization rule.

Approving a rule in advance is still a human decision, and a weighty one, because it covers changes nobody has seen yet. It moves authorization from each change to the rule; it does not hand authority to the agent. Such a rule needs measurable conditions, a narrow scope, an expiry date, and somebody who can switch it off. The evidence that a change meets the conditions must come from checks the agent does not control, never from the agent's own statement that it is done.

### What would prove this wrong

The forecast that directing agents becomes a main activity for many developers would look weak if, by 2029, careful studies showed little net benefit after review and rework, if the costs of security incidents or maintenance pushed teams back, or if regulation or price made delegation unattractive. It would look too cautious if well-measured studies found large gains that lasted after review and rework, or if agents reliably found gaps in intent by themselves, such as asking "whose reservation?" without being prompted.

---

## Skills, Careers, and Junior Developers

This article makes no prediction about the number of developer jobs. The sources above do not support one.

The mix of skills is easier to discuss. If agents produce more of the code, these become more valuable:

- **Requirements:** turning a wish into criteria someone can check, and noticing what is missing.
- **Testing and evaluation:** asking what a passing result proves.
- **Architecture:** drawing boundaries that let work be divided and reviewed safely.
- **Security:** thinking about who else could reach this, and what the agent itself can reach.
- **Communication:** writing so that a colleague, or an agent, can act without guessing.
- **Orchestration:** choosing what to delegate, in what size, with what permissions.

None of them replaces knowing how to program. Sam's question took one line to ask and years of reading code to think of. Being able to *evaluate* code may become worth more than being able to *produce* it quickly, and evaluation is usually learned by producing.

That creates a problem for people starting out. Small, routine tasks have traditionally been how juniors learn, and they are also the easiest tasks to delegate. In the skill formation trial, participants who used AI to build understanding, for example by asking for explanations or asking conceptual questions, scored higher on the quiz than those who simply handed the task over. Participants chose how to use the AI and were not assigned a style, and some of those groups had only two or three people. This is a hint and not proof, but it suggests that how people use AI matters, not only whether they do.

Teams can act on this now:

- Reserve some real tasks for learning, and accept that they take longer.
- Ask authors to explain a change in their own words before it is merged, whoever or whatever typed it.
- Let juniors write acceptance criteria and review agent changes alongside someone experienced, and say aloud what the experienced reviewer notices.
- Practice debugging without an agent from time to time.
- Count mentoring as delivery work. If agents free up time, this is one of the best places to spend it.

An organization that stops growing juniors because agents handle the small tasks may find, some years later, that nobody is left who can tell when the agents are wrong.

---

## Before You Direct Your First Agent Sprint

1. Can you state the outcome, the criteria, and the non-goals in writing?
2. Does each criterion say *whose* data or *which* cases it covers?
3. Is each task small enough to review with care?
4. Are the agents' limits enforced by permissions, and not only by instructions?
5. Will someone who did not direct the work review it?
6. Do you have time to review everything you are about to start?
7. Is a named person accountable for accepting, releasing, and rolling back?
8. Is there a task here that a person should do in order to learn?

If the answer to 6 is no, start fewer agents.

---

## Continue Deeper

[Discovery Is Not Authorization](../2026/discovery-is-not-authorization-ai-assisted-development.md) covers what an agent should do when it finds a problem outside its task, and how to write an issue that works as a work order. Read it before writing your first backlog items for agents.

[A Passing Agent Diff Is Not Project Authority](../2026/a-passing-agent-diff-is-not-project-authority.md) follows two real AI-assisted pull requests and shows what automated checks missed.

[Why an AI Tool Call Is a Proposal, Not Authority](../2026/why-ai-tool-call-is-only-a-proposal.md) applies the same boundary inside an application, where a model asks to run an operation while the system is live.

[How to Test That a Denied Operation Never Executes](../2026/test-denied-operation-never-executes.md) expands on the last check in this article's example: confirming that nothing changed, not only that the response said no.

---

## Authorship and Review Disclosure

This article was drafted by Claude, an AI model made by Anthropic, from an issue and direction supplied by Christopher D. Cavell. Anthropic sells AI coding tools, and one of the studies cited here is its own. JetBrains, GitHub, and Google, which runs DORA, also sell AI tools. Weigh the framing accordingly. Evaluations from Copilot, ChatGPT, Grok, Gemini, Meta AI, and Perplexity informed several revisions; their comments were treated as proposals, not as authority or independent human review. The draft is a proposal. Cavell retains responsibility for factual review and the decision to publish.

---

## The Short Answer

This article's forecast is that developers will not stop writing code in the next three years, but that for many of them it may stop being the main thing they are valued for. Agents can already propose a great deal of working software. They can also pass every test while missing the point, because the point was never written down.

So the job moves toward the two ends of the work: saying clearly what is wanted, and deciding honestly whether it was delivered. Calling that person a Scrum Master undersells the technical judgment involved and misdescribes Scrum. They are a developer who increasingly defines, verifies, and authorizes work that AI can implement.

Production can be automated. Responsibility for it still has to belong to someone. When software can be written without you, which decisions will you insist on making yourself?

---

## Appendix: Complete Code

The example is one project that holds the two endpoint versions and the tests. It uses a test-only sign-in and an in-memory store, so it demonstrates the missing ownership check and nothing else. It is not a template for a production endpoint. What should happen when a member cancels the same reservation twice is not specified; this code reports success both times, which is one reasonable choice.

Verified with .NET SDK 10.0.405 (runtime 10.0.16) on Linux x64, with warnings treated as errors. xUnit v3 test projects are ordinary programs, so you can put both files in an empty folder and run them directly:

```bash
dotnet run
```

Each of three consecutive runs ended with this result (the time varied):

```text
ToolLibrary  Total: 11, Errors: 0, Failed: 0, Skipped: 0, Not Run: 0
```

The AsiBackbone Learning repository's automated checks do not run the example. The packages remain under their own licenses.

A passing test is not always good news. For the first proposal, `Another_members_reservation` passes because Ana *can* cancel Ben's reservation. That case documents the defect; it does not show that the endpoint is safe. The missing-ID test runs only against the revised version, because the first proposal never looks at who is asking.

`ToolLibrary.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk.Web">
  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
    <OutputType>Exe</OutputType>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Microsoft.AspNetCore.TestHost" Version="10.0.16" />
    <PackageReference Include="xunit.v3" Version="3.2.2" />
  </ItemGroup>
</Project>
```

`ReservationCancellation.cs`:

```csharp
using System.Net;
using System.Security.Claims;
using System.Text.Encodings.Web;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.Options;
using Xunit;

namespace ToolLibrary;

public enum CancelResult { Canceled, NotFound, AlreadyPickedUp }

public sealed record Reservation(int Id, string MemberId, bool PickedUp, bool Canceled = false);

public sealed class ReservationStore
{
    private readonly Lock gate = new();
    private readonly Dictionary<int, Reservation> reservations = new()
    {
        [1] = new(1, "ana", PickedUp: false),
        [2] = new(2, "ana", PickedUp: true),
        [3] = new(3, "ben", PickedUp: false)
    };

    public Reservation Get(int id)
    {
        lock (gate) { return reservations[id]; }
    }

    // First proposal: any signed-in member can cancel any reservation.
    public CancelResult Cancel(int id) => CancelWhere(id, _ => true);

    // Revised proposal: the owner is part of the lookup.
    public CancelResult CancelOwned(int id, string memberId) =>
        CancelWhere(id, r => r.MemberId == memberId);

    private CancelResult CancelWhere(int id, Func<Reservation, bool> visible)
    {
        lock (gate)
        {
            if (!reservations.TryGetValue(id, out Reservation? found) || !visible(found))
            {
                return CancelResult.NotFound;
            }

            if (found.PickedUp)
            {
                return CancelResult.AlreadyPickedUp;
            }

            reservations[id] = found with { Canceled = true };
            return CancelResult.Canceled;
        }
    }
}

public static class CancellationEndpoints
{
    public static void MapFirstProposal(this WebApplication app) =>
        app.MapPost("/reservations/{id:int}/cancel",
            (int id, ReservationStore store) => ToResponse(store.Cancel(id)))
            .RequireAuthorization();

    public static void MapRevisedProposal(this WebApplication app) =>
        app.MapPost("/reservations/{id:int}/cancel",
            (int id, ClaimsPrincipal user, ReservationStore store) =>
                user.FindFirstValue(ClaimTypes.NameIdentifier) is { Length: > 0 } memberId
                    ? ToResponse(store.CancelOwned(id, memberId))
                    : Results.Forbid())
            .RequireAuthorization();

    private static IResult ToResponse(CancelResult result) => result switch
    {
        CancelResult.Canceled => Results.NoContent(),
        CancelResult.NotFound => Results.NotFound(),
        CancelResult.AlreadyPickedUp => Results.Conflict(),
        _ => throw new InvalidOperationException($"Unexpected result: {result}")
    };
}

// Test-only sign-in: trusts a header. Never use this outside a test host.
public sealed class HeaderSignIn(
    IOptionsMonitor<AuthenticationSchemeOptions> options, ILoggerFactory logger, UrlEncoder encoder)
    : AuthenticationHandler<AuthenticationSchemeOptions>(options, logger, encoder)
{
    protected override Task<AuthenticateResult> HandleAuthenticateAsync()
    {
        string? member = Request.Headers["X-Test-Member"];
        if (string.IsNullOrEmpty(member))
        {
            return Task.FromResult(AuthenticateResult.NoResult());
        }

        // "no-id" is signed in, but carries no member identifier.
        Claim[] claims = member == "no-id" ? [] : [new(ClaimTypes.NameIdentifier, member)];
        ClaimsIdentity identity = new(claims, Scheme.Name);
        return Task.FromResult(AuthenticateResult.Success(
            new AuthenticationTicket(new ClaimsPrincipal(identity), Scheme.Name)));
    }
}

public sealed class CancellationTests
{
    // The four tests delivered with the first proposal, run against both versions.
    [Theory]
    [InlineData(false, null, 1, HttpStatusCode.Unauthorized)]
    [InlineData(false, "ana", 1, HttpStatusCode.NoContent)]
    [InlineData(false, "ana", 2, HttpStatusCode.Conflict)]
    [InlineData(false, "ana", 99, HttpStatusCode.NotFound)]
    [InlineData(true, null, 1, HttpStatusCode.Unauthorized)]
    [InlineData(true, "ana", 1, HttpStatusCode.NoContent)]
    [InlineData(true, "ana", 2, HttpStatusCode.Conflict)]
    [InlineData(true, "ana", 99, HttpStatusCode.NotFound)]
    public async Task Delivered_tests_pass(bool revised, string? member, int id, HttpStatusCode expected)
    {
        (HttpStatusCode status, _) = await CancelAsync(revised, member, id);
        Assert.Equal(expected, status);
    }

    // The question the delivered tests never asked. The first case documents the defect:
    // it passes because the first proposal lets Ana cancel Ben's reservation.
    [Theory]
    [InlineData(false, HttpStatusCode.NoContent, true)]
    [InlineData(true, HttpStatusCode.NotFound, false)]
    public async Task Another_members_reservation(bool revised, HttpStatusCode expected, bool canceled)
    {
        (HttpStatusCode status, ReservationStore store) = await CancelAsync(revised, "ana", 3);
        Assert.Equal(expected, status);
        Assert.Equal(canceled, store.Get(3).Canceled);
    }

    [Fact]
    public async Task Signed_in_without_a_member_id_is_refused()
    {
        (HttpStatusCode status, ReservationStore store) = await CancelAsync(revised: true, "no-id", 1);
        Assert.Equal(HttpStatusCode.Forbidden, status);
        Assert.False(store.Get(1).Canceled);
    }

    private static async Task<(HttpStatusCode, ReservationStore)> CancelAsync(
        bool revised, string? member, int id)
    {
        WebApplicationBuilder builder = WebApplication.CreateBuilder();
        builder.Logging.ClearProviders();
        builder.WebHost.UseTestServer();
        builder.Services.AddSingleton<ReservationStore>();
        builder.Services.AddAuthorization();
        builder.Services.AddAuthentication("Test")
            .AddScheme<AuthenticationSchemeOptions, HeaderSignIn>("Test", null);

        await using WebApplication app = builder.Build();
        if (revised) { app.MapRevisedProposal(); } else { app.MapFirstProposal(); }
        await app.StartAsync(TestContext.Current.CancellationToken);

        using HttpRequestMessage request = new(HttpMethod.Post, $"/reservations/{id}/cancel");
        if (member is not null) { request.Headers.Add("X-Test-Member", member); }

        using HttpResponseMessage response = await app.GetTestClient()
            .SendAsync(request, TestContext.Current.CancellationToken);
        return (response.StatusCode, app.Services.GetRequiredService<ReservationStore>());
    }
}
```

---
title: "Deckrd Rule: Second Opinion from codex"
description: "When to request an independent review from codex, and how to handle its findings"
version: 1.0.2
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rule: Second Opinion from codex

When your own analysis may be insufficient or biased, get an independent critical review
from codex with `/deckrd:deckrd-review`.

## Cases Where the Call Is Required

Call it automatically in the following situations.

| Situation                                                       | Recommended focus         |
| --------------------------------------------------------------- | ------------------------- |
| After `/deckrd review req` or `/deckrd review spec`             | `risk`                    |
| Before moving to the next phase (example: spec → impl)          | (none specified, overall) |
| When there is no deciding factor for a design decision          | `consistency`             |
| When the result of `/deckrd impl` or `/deckrd tasks` feels thin | `completeness`            |

## Cases Where the Call Is Recommended

Consider calling it in the following situations.

| Situation                                               | Recommended focus |
| ------------------------------------------------------- | ----------------- |
| The implementation approach has failed twice            | `feasibility`     |
| Requirements feel vague after `/deckrd req`             | `completeness`    |
| The specification depends heavily on an external system | `risk`            |

## Difference in Roles from the Assistant's Own Review

| Viewpoint | Assistant review (`/deckrd review`) | codex second opinion             |
| --------- | ----------------------------------- | -------------------------------- |
| Position  | Primary analyst, constructive       | Independent critic, adversarial  |
| Purpose   | Mature the document                 | Question the premises themselves |
| Output    | Findings + DR entries               | Risks, omissions, blind spots    |
| Tone      | Cooperative                         | Devil's advocate                 |

## Handling Findings

| Response   | Procedure                                                        |
| ---------- | ---------------------------------------------------------------- |
| Accept     | Before the next command, record which findings you will address  |
| Reject     | Always give a reason. Silently ignoring a finding is not allowed |
| Dig deeper | Use `q` in the same session to ask codex follow-up questions     |

For features involving external interfaces or data persistence, do not skip the second opinion for
`req` and `spec` and move on to the next phase.

## Common Rationalizations

| Excuse                                         | Rebuttal                                                                                               |
| ---------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| I am confident, so no second opinion is needed | Confidence and correctness correlate weakly. Blind spots hide exactly when you are sure                |
| Calling codex is costly                        | It costs more when a wrong decision becomes debugging downstream (spec / impl / commit)                |
| A second opinion only produces noise           | Noise comes from prompts that do not narrow the scope. It is no reason to skip even the required cases |

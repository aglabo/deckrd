---
title: "Deckrd Rule: Second Opinion by codex"
description: "When to request an independent codex review, and how to handle findings"
version: 1.0.2
---

## Deckrd Rule: Second Opinion by codex

Claude's analysis may be insufficient or biased.
Then get an independent critical review from codex: `/deckrd:deckrd-review`.

## Required

Invoke automatically:

| Situation                                              | Recommended focus |
| ------------------------------------------------------ | ----------------- |
| After `/deckrd review req` or `/deckrd review spec`    | `risk`            |
| Before moving to the next phase (e.g. spec → impl)     | (none; overall)   |
| A design decision is unclear                           | `consistency`     |
| Results of `/deckrd impl` or `/deckrd tasks` feel thin | `completeness`    |

## Recommended

Consider invoking:

| Situation                                    | Recommended focus |
| -------------------------------------------- | ----------------- |
| An implementation approach failed twice      | `feasibility`     |
| Requirements feel vague after `/deckrd req`  | `completeness`    |
| The spec depends heavily on external systems | `risk`            |

## Roles compared with Claude review

| Aspect  | Claude review (`/deckrd review`) | codex second opinion             |
| ------- | -------------------------------- | -------------------------------- |
| Stance  | Primary analyst, constructive    | Independent critic, adversarial  |
| Purpose | Mature the document              | Question the premises themselves |
| Output  | Findings + DR entries            | Risks, gaps, blind spots         |
| Tone    | Cooperative                      | Devil's advocate                 |

## Handling findings

| Response | Procedure                                              |
| -------- | ------------------------------------------------------ |
| Accept   | Record the findings to address before the next command |
| Reject   | Always give a reason. No silent ignoring.              |
| Dig in   | Ask follow-ups with `q` in the same session            |

Features with external interfaces or data persistence need `req` and `spec` second opinions.
Never advance without them.

## Common Rationalizations

| Excuse                                         | Rebuttal                                                                             |
| ---------------------------------------------- | ------------------------------------------------------------------------------------ |
| I am confident, so no second opinion is needed | Confidence correlates poorly with correctness. Blind spots hide when you are sure    |
| Calling codex is expensive                     | A wrong decision that becomes downstream debugging (spec / impl / commit) costs more |
| A second opinion is only noise                 | Noise comes from unscoped prompts. It is no reason to skip even the required cases   |

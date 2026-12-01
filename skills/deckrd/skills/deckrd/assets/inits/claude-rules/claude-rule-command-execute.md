---
title: "Claude Rule: Command Execution"
description: "Pass slash command arguments to the skill unchanged, and do not change explicit flags by guesswork"
version: 1.0.1
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  -->

## Claude Rule: Command Execution

## Principle: Pass `/<command>` + Arguments to the Skill Unchanged

When the user enters the `/<command> <arguments>` form (slash command),
**do not interpret or modify the arguments. Pass them unchanged to the matching skill and run it.**

- For `/<command>`, start the matching skill with the `Skill` tool, and let the arguments be processed by the steps in
  the skill body
- **Do not do argument parsing, target selection, or command construction in your own way instead of the skill**
- **When the skill body defines parsing rules or execution steps, follow those steps to the letter**

## Prohibitions

- **Do not remove or change, on your own, flags in the command (such as `--dry-run`) because of later conversation or
  guesses**
- **Do not, on your own judgment, break an argument pattern for which the skill instructs "run once" into a loop of
  runs**
- Do not construct the command from similar past patterns or first impressions without reading the skill body carefully

## When a Flag and Natural Language Conflict

When an explicit flag of the original command (example: `--dry-run`) and a later user statement
(example: 「本番実行」, "run for real") disagree, **do not pick one on your own and execute.**
Ask the user, in the user's language, which one to adopt.

## Common Rationalizations

| Excuse                                               | Rebuttal                                                                                                   |
| ---------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Parsing the arguments myself is faster               | The skill body is the only authority. Parsing your own way ignores instructions and causes wrong execution |
| I ran a similar pattern this way before              | The correct way to run differs per argument pattern. Check the body every time                             |
| I was told 「本番実行」, so --dry-run is unnecessary | Do not override an explicit flag by conversation. Ask the user about the conflict                          |

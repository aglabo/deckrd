---
title: "Code Comment Guideline"
description: "Criteria for what code comments should and should not say. Canonical source shared by comment-refiner and reviewers"
version: 1.0.0
---

<!-- markdownlint-disable line-length -->
<!-- cspell:words noqa jnchito -->

## Code Comment Guideline

The canonical source for code comments.
comment-refiner ([Role](../roles/comment-refiner.md)) and code reviewers use only this file as the standard.
MUST NOT copy its rules into prompts or command definitions.

Source: [9 patterns of poor AI code comments](https://qiita.com/jnchito/items/636c519c0b1d347c79b7) (@jnchito, Japanese).
C-1 to C-9 are the article's 9 patterns; C-10 is its supplement (write specs in tests).

## 1. Basic stance

- Often, no comment is better. Unneeded comments are noise.
- Comment only the "why" that the code cannot show.
- Doubt AI-written comments: they are often unneeded or wrong.
- When unsure, delete. If that loses a "why" and the reader would struggle, rewrite instead.

## 2. Rules

Record findings by rule ID.

### C-1: Do not write what the code shows

Delete descriptions of what the code does. Keep only content answering "why do it this way".

```ruby
# NG: paraphrases the code
def total_price
  # Return the sum of unit price x quantity as the total
  items.sum { |item| item.unit_price * item.quantity }
end

# OK: gives a reason the code cannot show
def total_price
  # unit_price may have decimals, so convert to BigDecimal
  # with to_d to avoid rounding errors
  items.sum { |item| item.unit_price.to_d * item.quantity }
end
```

### C-2: Place a comment right before the code it explains

A function overview goes right before the definition; a step's explanation right before that step.
A step explanation before the definition reads as describing the whole function.
If the moved comment would violate C-1, delete it instead.

### C-3: Do not write change history

Change history in any language belongs in commit messages or PRs, not comments.
Typical phrasings:

- 「〜になった」 ("now is …")
- 「以前は〜だった」 ("used to be …")

Tell readers only the current behavior.

Exception: past behavior may be tightly bound to the current implementation.
If not knowing it invites a wrong change, write it as a present-tense reason.

### C-4: Do not describe callers in the callee

A function comment states only what the function does (its contract).
"Where and when it is called" goes stale as callers grow. Move caller circumstances to the calling code.

### C-5: Use the same terms as the code

Do not use terms absent from the code without explaining them. Match identifiers and values.

```ruby
# NG: the code checks single_coil, the comment talks about something else
# Humbuckers have little noise, so there is no problem
use(:noise_suppressor) if guitar.pickup == :single_coil

# OK
# Single coils are noisy, so suppress the noise with a noise suppressor
use(:noise_suppressor) if guitar.pickup == :single_coil
```

### C-6: Write natural sentences with one reading

Reread for a single meaning. Rewrite ambiguous modification or unnatural phrasing.
If rewriting would change a factual claim, confirm the correct fact first; never guess.

```ruby
# NG: does cancelling stop only auto-renewal, or finalizing too?
# Cancelling stops finalizing the draft order and auto-renewal, so do nothing to it
return if draft?

# OK
# A draft order is never finalized or auto-renewed, so cancelling skips it
return if draft?
```

### C-7: Answer the reader's next question

If a comment leaves "then why is it still here?" or "may I delete it?", add the answer.

```ruby
# NG: why is it kept?
# This class is not used from the screens
class Attachment < ApplicationRecord

# OK
# No longer used on screens, but the model and table stay
# to retain previously registered data
class Attachment < ApplicationRecord
```

### C-8: Do not write the same thing in both caller and callee

Keep one, normally in the caller, which knows the circumstances.

### C-9: Do not write about things outside the code's responsibility

Do not put upper-layer matters (screens, controllers, specific commands) in lower layers.
Lower layers are models and library functions. It implies a dependency between layers.
Exception only for a special reason.

```ruby
class Guitar < ApplicationRecord
  # NG: screen behavior described in a model
  # The edit screen switches its fields by body type
  BODY_TYPES = %w(solid flat_top archtop)
end

class Guitar < ApplicationRecord
  # OK: only what the model itself defines
  # Body types a guitar can have
  BODY_TYPES = %w(solid flat_top archtop)
end
```

### C-10: Write specifications in tests, not comments

Express "when X, then Y" behavior as test case names.
If a matching test exists, delete the comment. If not, keep it and report adding a test as a proposal (do not write code or tests).

## 3. Doc comments (shdoc / JSDoc / docstring)

Contract tags carry information in languages whose types or signatures cannot express it.

| Target                                                                    | Handling                                                        |
| ------------------------------------------------------------------------- | --------------------------------------------------------------- |
| Contract of arguments, return value, stdout, exit code, exceptions        | Keep. If it disagrees with the code, fix it to match (C-5)      |
| Summary that only restates the function name (e.g. `get_user - Get user`) | Delete (C-1). Contract tags may remain alone                    |
| Caller lists (`@see caller`, "Called by ...")                             | Delete (C-4)                                                    |
| Same explanation duplicated from another function                         | Delete one (C-8)                                                |
| `@example`                                                                | Keep only if usage has a pitfall. Delete obvious examples (C-1) |
| `@version`, change history, creation date                                 | Delete unless the file header convention requires them (C-3)    |

## 4. Comments that must not be touched

The rules do not apply to these. Do not change or delete them.

- Shebang (`#!`), encoding declarations
- License and copyright notices
- Lines set by the project's file header convention (e.g. `# src:`, `# @(#)`)
- Tool directives, such as:
  - `shellcheck`
  - `eslint-disable`
  - `markdownlint`
  - `textlint`
  - `cspell`
  - `prettier-ignore`
  - `# type: ignore`
  - `# noqa`
  - `//go:`
  - `#[allow]`
- Generated-code markers (`Code generated ... DO NOT EDIT`, etc.)
- `TODO` / `FIXME` with an Issue number or URL (open work). A `TODO` without a number is `ask`

## 5. Quick decision table

| Found                                      | Action                         | Rule |
| ------------------------------------------ | ------------------------------ | ---- |
| Paraphrase of the code                     | Delete                         | C-1  |
| Step explanation before the definition     | Move (or delete)               | C-2  |
| 「〜になった」「以前は」 (change history)  | Delete (history goes to PR)    | C-3  |
| Caller circumstances                       | Move to the caller             | C-4  |
| Term absent from the code                  | Fix the term                   | C-5  |
| Two readings, or unnatural sentence        | Rewrite                        | C-6  |
| Next question left open                    | Add the reason (needs confirm) | C-7  |
| Same explanation in two places             | Delete one                     | C-8  |
| Upper-layer matter in a lower layer        | Delete                         | C-9  |
| Behavior description with an existing test | Delete                         | C-10 |

## 6. Change History

| Date       | Version | Description     |
| ---------- | ------- | --------------- |
| 2026-11-09 | 1.0.0   | Initial version |

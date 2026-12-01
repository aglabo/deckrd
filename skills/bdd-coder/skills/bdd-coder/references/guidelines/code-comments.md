---
title: "Code Comment Guideline"
description: "Criteria for what to write and what not to write in code comments. The canonical source shared by comment-refiner and reviewers"
version: 1.0.0
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  -->
<!-- markdownlint-disable line-length -->
<!-- cspell:words noqa jnchito -->

## Code Comment Guideline

Treat this file as the canonical source for how to write code comments.
comment-refiner ([Role](../roles/comment-refiner.md)), which rewrites existing comments, and code reviewers both use only this file as their criteria.
Do not copy the text of these rules into prompts or command definitions.

Source: [AIにありがちな「イマイチなコードコメント」9パターン](https://qiita.com/jnchito/items/636c519c0b1d347c79b7) (@jnchito; a Japanese article on 9 patterns of poor code comments common in AI output).
C-1 to C-9 in this file correspond to the 9 patterns of the article. C-10 corresponds to its supplementary note (write specifications in tests).

## 1. Basic Position

- In many cases, no comment is better. An unneeded comment is noise and makes the code harder to read.
- Write in a comment only the "why" that a reader cannot learn from the code.
- A comment written by AI is often unneeded or wrong, even when it looks plausible. Read it with doubt.
- When in doubt, choose to delete. But if the "why" would be lost and the reader would have trouble, rewrite it instead of deleting it.

## 2. Rules

Each rule has an ID. Record findings with this ID.

### C-1: Do not write what the code already shows

Delete explanations of what the code does. Keep only content that answers the reader's question "why is it done this way?".

```ruby
# NG: restates the code
def total_price
  # Returns the sum of unit price x quantity as the total amount
  items.sum { |item| item.unit_price * item.quantity }
end

# OK: gives a reason that the code alone does not show
def total_price
  # unit_price may contain decimals, so call to_d to convert it
  # to BigDecimal and avoid rounding errors
  items.sum { |item| item.unit_price.to_d * item.quantity }
end
```

### C-2: Place a comment right before the code it explains

Write the summary of a function right before its definition. Write the explanation of a single step right before that step.
If the explanation of a step is placed right before the definition, it reads as the description of the whole function.
If the comment falls under C-1 after the move, delete it instead of moving it.

```ruby
# NG: the explanation of a step looks like the summary of the function
# Do nothing if tired
def play_guitar
  return if tired?
  guitar.play
end
```

### C-3: Do not write the history of changes

Write "it now does X" (`〜になった`) or "it used to be Y" (`以前は〜だった`) in the commit message or the PR.
Tell the reader only the current specification.
Exception: when a past specification is strongly tied to the current implementation, and a reader who does not know it would change the code by mistake, write it as a reason in the present tense.

```ruby
# NG
# Wearing a helmet when riding a bicycle became mandatory
raise NoHelmetError unless rider.with_helmet?
```

### C-4: Do not write about callers in the called code

In a function comment, write only what the function does (its contract).
"Where and when it is called" goes out of date each time a caller is added.
Move the circumstances of a caller to a comment in the calling code.

```ruby
# NG
# FooController and BarController do ... when ..., so cancel the payment before ...
def cancel_payment
```

### C-5: Use the same terms as the names in the code

Do not use a term that does not appear in the code without explaining it. Match the terms in comments to identifiers and values.

```ruby
# NG: the code checks single_coil, but the comment talks about something else
# A humbucker has little noise, so no problem occurs
use(:noise_suppressor) if guitar.pickup == :single_coil

# OK
# A single coil is noisy, so suppress the noise with a noise suppressor
use(:noise_suppressor) if guitar.pickup == :single_coil
```

### C-6: Write natural sentences that can be read in only one way

Read the comment again and check that it has only one meaning. Rewrite ambiguous modifiers and unnatural phrases.
If a rewrite would change a factual claim, confirm the correct fact before you rewrite (do not write a guess).

The following Japanese example is ambiguous. The reader cannot tell "confirm the draft order and stop auto-renewal" from "stop both the confirmation and the auto-renewal".

```ruby
# NG: 「確定して自動継続を止める」のか「確定も自動継続も止める」のか読み分けられない
# 解約すると仮注文の確定と自動継続を止めるので、仮注文には何もしない
return if draft?
```

### C-7: Go one step further and answer the reader's next question

If a reader of the comment would still ask "then why is it still here?" or "may I delete it?", write the answer too.

```ruby
# NG: does not tell "then why is it kept?"
# This class is not used from the UI
class Attachment < ApplicationRecord

# OK
# No longer used in the UI, but the model and table are kept
# to retain data registered in the past
class Attachment < ApplicationRecord
```

### C-8: Do not write the same content in both the caller and the called code

Keep it in only one of them. Usually, keep it in the caller, which knows the circumstances.

```ruby
class Account < ApplicationRecord
  # When an account is deleted, also cancel the payment
  after_destroy :cancel_payment

  # NG: duplicates the explanation above
  # When an account is deleted, also cancel the payment
  def cancel_payment
```

### C-9: Do not write about matters outside the responsibility of the code

Do not write the circumstances of an upper layer (screen, controller, specific command) in a lower layer (model, library function).
Doing so makes it look as if there is a dependency between the layers. Make an exception only for a special reason.

```ruby
class Guitar < ApplicationRecord
  # NG: talks about the screen in a model
  # The ... of the edit screen switches the display according to ...
  BODY_TYPES = %w(solid flat_top archtop)
end
```

### C-10: Write specifications in tests, not in comments

Express an explanation of behavior such as "when X is done, Y happens" as a test case name.
If a matching test exists, delete the comment. If no test exists, keep the comment and report adding a test as a suggestion (do not write code or tests).

## 3. Doc Comments (shdoc / JSDoc / docstring)

In languages where types or signatures cannot express the contract of a function, the tags that state it carry information. Handle them by the following criteria.

| Subject                                                                    | Handling                                                              |
| -------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| Contract of arguments, return value, stdout, exit code, exceptions         | Keep. If it disagrees with the code, fix it to match the code (C-5)   |
| Summary that only rephrases the function name (e.g. `get_user - Get user`) | Delete (C-1). You may keep only the contract tags                     |
| List of callers (`@see caller`, "Called by ...")                           | Delete (C-4)                                                          |
| Duplicate of the same explanation on another function                      | Delete one of them (C-8)                                              |
| `@example`                                                                 | Keep only when the usage has a pitfall. Delete obvious examples (C-1) |
| `@version`, change history, creation date                                  | Delete unless the file header convention requires it (C-3)            |

## 4. Comments You Must Not Touch

The following comments are outside the scope of the rules. Do not change or delete them.

- shebang (`#!`), encoding declarations
- License and copyright notices, and lines fixed by the file header convention of the project (e.g. `# src:`, `# @(#)`)
- Tool directives: `shellcheck`, `eslint-disable`, `markdownlint`, `textlint`, `cspell`, `prettier-ignore`, `# type: ignore`, `# noqa`, `//go:`, `#[allow]`, and so on
- Markers of generated code (`Code generated ... DO NOT EDIT` and so on)
- `TODO` / `FIXME` with an issue number or URL (because they point to unfinished work). Treat a `TODO` without a number as `ask`

## 5. Quick Reference

| What you found                                              | Action                          | Rule |
| ----------------------------------------------------------- | ------------------------------- | ---- |
| Restates the code                                           | Delete                          | C-1  |
| Explanation of a step is right before a definition          | Move (or delete)                | C-2  |
| "It now does X" (「〜になった」), "previously" (「以前は」) | Delete (history goes to the PR) | C-3  |
| Circumstances of a caller                                   | Move to the caller              | C-4  |
| Term not in the code                                        | Fix the term                    | C-5  |
| Sentence readable in two ways, or unnatural                 | Rewrite                         | C-6  |
| A next question remains                                     | Add the reason (needs checking) | C-7  |
| Same explanation in 2 places                                | Delete one                      | C-8  |
| Upper-layer matter in a lower layer                         | Delete                          | C-9  |
| Explanation of behavior, and a test exists                  | Delete                          | C-10 |

## 6. Change History

| Date       | Version | Description     |
| ---------- | ------- | --------------- |
| 2026-11-09 | 1.0.0   | Initial version |

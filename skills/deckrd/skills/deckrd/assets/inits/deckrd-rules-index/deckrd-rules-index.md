---
title: "Deckrd Rules: Index"
description: "Index of the Deckrd rules. The rule bodies are in docs/.deckrd/rules/; Read them when needed"
version: 2.3.1
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rules: Index

The Deckrd rule bodies are under `docs/.deckrd/rules/`. This file is an index and
does not contain the content of the rules.

**Check the "When to read" column in the table below, and Read
`docs/.deckrd/rules/<ファイル名>` (`<ファイル名>` = file name) before you start the matching work.**
Do not consider a rule satisfied based on memory or guesswork.

These rule files are in English. That does not change the output language: reply to the user in the user's language.

## Rule List

| File name                            | Content                                                                                                   | When to read                                                                                                             |
| ------------------------------------ | --------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| `deckrd-rule-workflow.md`            | Command order gates, session, branch and commit rules                                                     | When you start work (always read it first)                                                                               |
| `deckrd-rule-bdd-cycle.md`           | RGR cycle triggers, exemptions, phase gates, and delegation to bdd-coder                                  | Before writing, fixing, or running code                                                                                  |
| `deckrd-rule-coding-guidelines.md`   | Libraries first, conciseness, functional style first, fail-first, naming, placement of shared definitions | Before writing implementation code                                                                                       |
| `deckrd-rule-testing-guidelines.md`  | Test hierarchy and categories, table-driven tests, test ID scope declarations and machine checks          | Before writing test code, and before numbering test IDs                                                                  |
| `deckrd-rule-runners.md`             | Run tests and lint through the project's scripts                                                          | Before running tests / lint / format                                                                                     |
| `deckrd-rule-document-model.md`      | Design chain, ID numbering and duplicate detection, naming, directory layout, term dictionary (UD)        | Before numbering an ID, creating a new document, creating a module directory, or creating / revising the term dictionary |
| `deckrd-rule-document-versioning.md` | SemVer numbering and synchronization with Change History                                                  | Before raising a document version                                                                                        |
| `deckrd-rule-second-opinion.md`      | When to request an independent review from codex, and how to handle findings                              | Before moving to the next phase, and when there is no deciding factor for a design decision                              |

### Skill-Side Guidelines

Before writing or reviewing a DR, Read the DR authoring guideline.
Its location is `references/guidelines/decision-record-authoring.md` of the deckrd skill.
Add a DR with `/deckrd dr --add`; the `dr-writer` agent writes it following this guideline.
Rewrite an existing DR with `/deckrd dr --refine`; the `dr-refiner` agent rewrites it following section 7 (refine rules)
of this guideline.

## Common Rationalizations

| Excuse                                            | Rebuttal                                                                                       |
| ------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| I can guess the content from the rule name        | The index is a summary, not the norm. Exemptions and procedures are written only in the bodies |
| Reading every time is wasteful                    | Use the room saved by no longer always loading them to read accurately the one rule you need   |
| I read it in a previous session, so I remember it | Rules get updated. There is no guarantee that what you consulted is the current version        |

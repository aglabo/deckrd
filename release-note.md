---
title: "deckrd v0.12.1 Release Note"
description: "Release Note: v0.12.1"
version: "0.12.1"
date: "2027-01-01"
summary:
  - bdd-coder checks all the specification files of a module and reports conflicts between them
  - Test numbers of 100 and higher are accepted
breaking: false
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  -->

## deckrd v0.12.1 - 2027-01-01

v0.12.1 is a bug fix release for `bdd-coder`.
If you split your specifications into several files, or have 100 or more test numbers, this release is for you.

## Highlights

### Split specification files are checked (bdd-coder)

- The spec coverage review now reads all the specification files of a module, not including `*.rev.md` drafts
- If the files expect different results for the same input of a function, you get a `CONFLICT:` report

### Test numbers of 100 and higher work (bdd-coder)

- You can use `N-` IDs such as `N-007-100`
- The test ID check accepts case IDs such as `T-CFG-GI-100`

## Other Changes

- The checklist header now correctly shows whether it came from a Task ID or a natural-language request (bdd-coder)
- `00` is no longer accepted as a Scenario number in an `N-` ID (bdd-coder)
- The testing guidelines and test ID check documents now describe numbers of 100 and higher (deckrd / bdd-coder)

## Migration

- A group ID of three or more segments that ends in `100` or higher, such as `T-API-ERR-404`,
  is now read as a case ID. Rename it.
- `T-API-404` is still a group ID.

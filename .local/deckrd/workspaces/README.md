---
title: Shared Notes Directory
description: Purpose and usage of the deckrd shared notes layer
---

## workspaces/

The **shared notes layer**: notes that must survive the session and belong to no module.

- Tracked by git.
- Not part of the design chain: no IDs, no references from documents.
- `/deckrd update --update` may overwrite this README. Keep notes in other files.

## What does not belong here

| Kind                                                                 | Where it goes                                   |
| -------------------------------------------------------------------- | ----------------------------------------------- |
| Checklists, phase intermediates, environment profiles, progress logs | `.local/deckrd/temp/` (never tracked)           |
| Notes about one module                                               | `docs/.deckrd/<namespace>/<module>/workspaces/` |

Anything reproducible by re-running a command belongs to the temporary layer.

Placement rules: `deckrd-rule-document-model.md`.

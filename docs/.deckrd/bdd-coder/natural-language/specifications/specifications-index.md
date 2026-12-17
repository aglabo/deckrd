---
title: "Design Specification Index: bdd-coder natural-language tasks"
based-on: requirements.md v7.1.0
dictionary: universal-dictionary.md v1.1.0
status: Draft
version: 1.4.1
created: "2026-12-17"
---

## 1. Overview

This specification is split by area.
Each functional requirement is specified in exactly one of the files below.
Constraints and non-functional requirements apply to every file they are relevant to.
Rule IDs are local to a file, so a reference from outside names the file and the rule ID.
See [DR-26](../decision-records.md#DR-26).

## 2. Files

| File                           | Area                                      | Requirements                                   | Issue      |
| ------------------------------ | ----------------------------------------- | ---------------------------------------------- | ---------- |
| `specifications-numbering.md`  | Per-module ID numbering and task addition | REQ-F-005, 015, 016, 018, 023, 033, 036 to 039 | #416, #417 |
| `specifications-module.md`     | Module selection and setup                | REQ-F-001 to 004, 008, 019 to 022, 034         | #417       |
| `specifications-recording.md`  | Natural-language task recording           | REQ-F-006, 007, 009 to 012, 029                | #417       |
| `specifications-resolution.md` | Task ID resolution and duplicate numbers  | REQ-F-013, 014, 017, 024 to 028, 035           | #417       |

The Issue column follows section 1.3 of `requirements.md`.
In the numbering file, REQ-F-005 belongs to #417.
REQ-F-015 is shared: its module creation part belongs to #416, and the rest to #417.
REQ-F-016 and 018, 023 and 033, and 036 belong to #416.

## 3. Change History

| Date       | Version | Description                                                                    |
| ---------- | ------- | ------------------------------------------------------------------------------ |
| 2026-12-17 | 1.0.0   | Initial specification                                                          |
| 2026-12-17 | 1.1.0   | Correct the issue assignment of REQ-F-005 and REQ-F-015; add REQ-F-034 and 035 |
| 2026-12-17 | 1.2.0   | Add REQ-F-036                                                                  |
| 2026-12-17 | 1.2.1   | Follow requirements 5.0.0                                                      |
| 2026-12-17 | 1.3.0   | Follow requirements 6.0.0 and the decision records up to DR-54                 |
| 2026-12-17 | 1.3.1   | Apply the fix review findings                                                  |
| 2026-12-17 | 1.3.2   | Cite requirements 6.1.0                                                        |
| 2026-12-17 | 1.3.3   | Cite requirements 6.2.0                                                        |
| 2026-12-17 | 1.3.4   | Cite requirements 7.0.0                                                        |
| 2026-12-17 | 1.4.0   | Follow the decision records up to DR-66                                        |
| 2026-12-18 | 1.4.1   | Cite requirements 7.1.0                                                        |

---
title: "Implementation Checklist"
module: "{{ MODULE }}"
status: Active
created: "{{ YYYY-MM-DD HH:MM:SS }}"
source: tasks.md
spec: specifications.md
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->
<!-- Write the checklist text in Japanese unless a different document language is specified. -->

> This document is the BDD execution checklist derived from tasks.md.
> Each test case expands into Red-Green-Refactor cycle check items with unique task IDs.

---

## 1. Overview

### 1.1 Task Hierarchy

| Level    | ID Format    | Definition                                                           |
| -------- | ------------ | -------------------------------------------------------------------- |
| Target   | `T-01`       | Function or class under test                                         |
| Scenario | `T-01-01`    | Specification behavior group (e.g. "Trim whitespace")                |
| Case     | `T-01-01-01` | Concrete input-output example (e.g. `" Alice "` → `"Hello, Alice!"`) |

> **Scenario** = a group of cases sharing the same behavioral contract from the specification.
> **Case** = one concrete input-output pair that exercises that behavior.

### 1.2 BDD Cycle Legend

| Phase         | Symbol | Meaning                                                                     |
| ------------- | ------ | --------------------------------------------------------------------------- |
| Red           | `-R`   | Write the test first and confirm that it fails                              |
| Green         | `-G`   | Write the minimum implementation that makes the test pass                   |
| Refactor      | `-F`   | Clean up the individual implementation code without changing behavior       |
| Test Refactor | `-TF`  | Optimize the tests after all Cases in the Scenario are done                 |
| Code Refactor | `-CF`  | Optimize the implementation code after all Scenarios in the Target are done |

---

## 2. Task Structure

```text
T-01: {{TEST_TARGET_NAME}}
  T-01-01: [正常] {{SCENARIO_BEHAVIOR_1}}
    T-01-01-01: {{CASE_INPUT_EXAMPLE_1}}  (R/G/F)
    T-01-01-02: {{CASE_INPUT_EXAMPLE_2}}  (R/G/F)
    T-01-01-TF: Scenario test refactoring

  T-01-02: [正常] {{SCENARIO_BEHAVIOR_2}}
    T-01-02-01: {{CASE_INPUT_EXAMPLE_1}}  (R/G/F)
    T-01-02-TF: Scenario test refactoring

  T-01-03: [異常] {{SCENARIO_ERROR_BEHAVIOR}}
    T-01-03-01: {{CASE_ERROR_INPUT_EXAMPLE}}  (R/G/F)
    T-01-03-TF: Error case test refactoring

  T-01-04: [エッジケース] {{SCENARIO_EDGE_BEHAVIOR}}
    T-01-04-01: {{CASE_EDGE_INPUT_EXAMPLE}}  (R/G/F)
    T-01-04-TF: Edge case test refactoring

  T-01-CF: Implementation code refactoring
```

---

## 3. Implementation Checklist

### T-01-01: [正常] {{SCENARIO_BEHAVIOR_1}}

> Requirement: {{REQ_F_NNN}} <!-- e.g. REQ-F-001 -->

#### T-01-01-01 — {{CASE_DESCRIPTION_STRING_1}}

| Input                        | Expected                        |
| ---------------------------- | ------------------------------- |
| `{{INPUT_STRING_EXAMPLE_1}}` | `{{EXPECTED_STRING_EXAMPLE_1}}` |

- [ ] **[T-01-01-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_STRING_EXAMPLE_1}})` and confirm that it fails
- [ ] **[T-01-01-01-G] Green** : Write the minimum implementation that makes the test pass
- [ ] **[T-01-01-01-F] Refactor** : Clean up the implementation and confirm that the tests still pass

#### T-01-01-02 — {{CASE_DESCRIPTION_STRING_2}}

| Input                        | Expected                        |
| ---------------------------- | ------------------------------- |
| `{{INPUT_STRING_EXAMPLE_2}}` | `{{EXPECTED_STRING_EXAMPLE_2}}` |

- [ ] **[T-01-01-02-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_STRING_EXAMPLE_2}})` and confirm that it fails
- [ ] **[T-01-01-02-G] Green** : Write the minimum implementation that makes the test pass
- [ ] **[T-01-01-02-F] Refactor** : Clean up the implementation and confirm that the tests still pass

#### T-01-01-TF — {{SCENARIO_BEHAVIOR_1}} test refactoring

> Do this after all Cases in T-01-01 are done

- [ ] **[T-01-01-TF] Test Refactor**: Remove duplication and redundancy from the {{SCENARIO_BEHAVIOR_1}} test cases and improve readability

---

### T-01-02: [正常] {{SCENARIO_BEHAVIOR_2}}

> Requirement: {{REQ_F_NNN}} <!-- e.g. REQ-F-001 -->

#### T-01-02-01 — {{CASE_DESCRIPTION_STRING_1}}

| Input                        | Expected                        |
| ---------------------------- | ------------------------------- |
| `{{INPUT_STRING_EXAMPLE_1}}` | `{{EXPECTED_STRING_EXAMPLE_1}}` |

- [ ] **[T-01-02-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_STRING_EXAMPLE_1}})` and confirm that it fails
- [ ] **[T-01-02-01-G] Green** : Write the minimum implementation that makes the test pass
- [ ] **[T-01-02-01-F] Refactor** : Clean up the implementation and confirm that the tests still pass

#### T-01-02-TF — {{SCENARIO_BEHAVIOR_2}} test refactoring

> Do this after all Cases in T-01-02 are done

- [ ] **[T-01-02-TF] Test Refactor**: Remove duplication and redundancy from the {{SCENARIO_BEHAVIOR_2}} test cases and improve readability

---

### T-01-03: [異常] {{SCENARIO_ERROR_BEHAVIOR}}

> Requirement: {{REQ_F_NNN}} <!-- e.g. REQ-F-001 -->

#### T-01-03-01 — {{CASE_ERROR_DESCRIPTION_STRING}}

| Input                            | Expected                            |
| -------------------------------- | ----------------------------------- |
| `{{INPUT_ERROR_STRING_EXAMPLE}}` | `{{EXPECTED_ERROR_STRING_EXAMPLE}}` |

- [ ] **[T-01-03-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_ERROR_STRING_EXAMPLE}})` and confirm that it fails
- [ ] **[T-01-03-01-G] Green** : Implement the error handling and confirm that the test passes
- [ ] **[T-01-03-01-F] Refactor** : Clean up the error handling implementation

#### T-01-03-TF — Error case test refactoring

> Do this after all Cases in T-01-03 are done

- [ ] **[T-01-03-TF] Test Refactor**: Remove duplication and redundancy from the error test cases and improve readability

---

### T-01-04: [エッジケース] {{SCENARIO_EDGE_BEHAVIOR}}

> Requirement: {{REQ_F_NNN}} <!-- e.g. REQ-F-001 -->

#### T-01-04-01 — {{CASE_EDGE_DESCRIPTION_STRING}}

| Input                           | Expected                           |
| ------------------------------- | ---------------------------------- |
| `{{INPUT_EDGE_STRING_EXAMPLE}}` | `{{EXPECTED_EDGE_STRING_EXAMPLE}}` |

- [ ] **[T-01-04-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_EDGE_STRING_EXAMPLE}})` and confirm that it fails
- [ ] **[T-01-04-01-G] Green** : Confirm that the edge case is handled correctly
- [ ] **[T-01-04-01-F] Refactor** : Confirm that the edge case handling has no special branch, and clean it up

#### T-01-04-TF — Edge case test refactoring

> Do this after all Cases in T-01-04 are done

- [ ] **[T-01-04-TF] Test Refactor**: Remove duplication and redundancy from the edge test cases and improve readability

---

### T-01-CF — Implementation code refactoring

> Do this after all Scenarios (T-01-01 to T-01-04) are done

- [ ] **[T-01-CF] Code Refactor**: Review the whole implementation code. Remove duplication, improve naming, and optimize the structure. Confirm that all tests still pass

---

## 4. Task ID Mapping

| Task ID    | Category            | Input                            | Expected                            | Requirement   |
| ---------- | ------------------- | -------------------------------- | ----------------------------------- | ------------- |
| T-01-01-01 | 正常                | `{{INPUT_STRING_EXAMPLE_1}}`     | `{{EXPECTED_STRING_EXAMPLE_1}}`     | {{REQ_F_NNN}} |
| T-01-01-02 | 正常                | `{{INPUT_STRING_EXAMPLE_2}}`     | `{{EXPECTED_STRING_EXAMPLE_2}}`     | {{REQ_F_NNN}} |
| T-01-01-TF | 正常 (テスト整理)   | —                                | Optimize tests                      | —             |
| T-01-02-01 | 正常                | `{{INPUT_STRING_EXAMPLE_1}}`     | `{{EXPECTED_STRING_EXAMPLE_1}}`     | {{REQ_F_NNN}} |
| T-01-02-TF | 正常 (テスト整理)   | —                                | Optimize tests                      | —             |
| T-01-03-01 | 異常                | `{{INPUT_ERROR_STRING_EXAMPLE}}` | `{{EXPECTED_ERROR_STRING_EXAMPLE}}` | {{REQ_F_NNN}} |
| T-01-03-TF | 異常 (テスト整理)   | —                                | Optimize tests                      | —             |
| T-01-04-01 | エッジケース        | `{{INPUT_EDGE_STRING_EXAMPLE}}`  | `{{EXPECTED_EDGE_STRING_EXAMPLE}}`  | {{REQ_F_NNN}} |
| T-01-04-TF | エッジ (テスト整理) | —                                | Optimize tests                      | —             |
| T-01-CF    | 実装コード整理      | —                                | Optimize implementation code        | —             |

---

## 5. Traceability

| Requirement ID | AC ID  | Covered By             |
| -------------- | ------ | ---------------------- |
| REQ-F-001      | AC-001 | T-01-01-01, T-01-01-02 |
| REQ-F-001      | AC-002 | T-01-02-01             |
| REQ-F-002      | AC-003 | T-01-03-01, T-01-04-01 |

---

<!--
Task ID Format: T-<Target>-<Scenario>-<Case>[-Phase]

Levels:
  Target   (T-01)        : function or class under test
  Scenario (T-01-01)     : specification behavior group
  Case     (T-01-01-01)  : concrete input-output example
  Phase    (-R/-G/-F)    : BDD cycle phase (checklist items only)

Special suffixes:
  -TF  = Test Refactor  (after all Cases in a Scenario are done)
  -CF  = Code Refactor  (after all Scenarios in a Target are done)

Variable naming convention:
  {{INPUT_STRING_EXAMPLE_N}}    : concrete string input example
  {{EXPECTED_STRING_EXAMPLE_N}} : concrete string expected output
  {{INPUT_ERROR_STRING_EXAMPLE}}: concrete error-case input
  {{INPUT_EDGE_STRING_EXAMPLE}} : concrete edge-case input
  {{REQ_F_NNN}}                 : Functional Requirement ID from requirements.md (e.g. REQ-F-001, stable)
  AC-NNN                        : Acceptance Criteria ID — child of REQ-F (e.g. AC-001)
  {{FUNCTION_NAME}}             : exact function/method name from implementation.md

Examples:
  T-01-02-03    = Target 01, Scenario 02, Case 03
  T-01-02-03-R  = Red phase of Case 03
  T-01-02-03-G  = Green phase of Case 03
  T-01-02-03-F  = Refactor phase of Case 03
  T-01-02-TF    = Test Refactor for Scenario 02
  T-01-CF       = Code Refactor for Target 01
-->

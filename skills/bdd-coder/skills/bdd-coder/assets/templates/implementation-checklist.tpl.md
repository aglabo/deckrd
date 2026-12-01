---
title: "Implementation Checklist"
source: "tasks.md task or natural-language task"
status: Active
created: "{{ YYYY-MM-DD HH:MM:SS }}"
task_id: "{{ TASK_ID }}"
tasks_md: "{{ TASKS_MD }}"
write_back: pending
---

<!-- markdownlint-disable line-length -->

> This checklist is derived from a task in `tasks.md` or from a natural-language task.
> Each test case expands into Red-Green-Refactor cycle check items with unique task IDs.

---

## 1. Overview

### 1.1 Task Hierarchy

The ID prefix is `T-` (a task in `tasks.md`) or `N-` (a natural-language task). Match the prefix of `task_id`.

| Level    | ID Format    | Definition                                                           |
| -------- | ------------ | -------------------------------------------------------------------- |
| Target   | `T-01`       | Function or class under test                                         |
| Scenario | `T-01-01`    | Specification behavior group (e.g. "Trim whitespace")                |
| Case     | `T-01-01-01` | Concrete input-output example (e.g. `" Alice "` → `"Hello, Alice!"`) |

### 1.2 BDD Cycle Legend

| Phase         | Symbol | Meaning                                                                    |
| ------------- | ------ | -------------------------------------------------------------------------- |
| Red           | `-R`   | Write the test first and confirm that it fails                             |
| Green         | `-G`   | Write the minimum implementation that makes the test pass                  |
| Refactor      | `-F`   | Clean up the implementation code without changing behavior                 |
| Test Refactor | `-TF`  | Optimize the tests after all Cases in the Scenario are done                |
| Code Refactor | `-CF`  | Optimize the implementation code after all Scenarios in this file are done |

---

## 2. Task Structure

```text
T-01: {{TEST_TARGET_NAME}}
  T-01-01: [正常] {{SCENARIO_BEHAVIOR_1}}
    T-01-01-01: {{CASE_DESCRIPTION}}  (R/G/F)   ← 1 Case per equivalence class
    T-01-01-TF: Scenario test refactoring

  T-01-02: [異常] {{SCENARIO_ERROR_BEHAVIOR}}
    T-01-02-01: {{CASE_ERROR_DESCRIPTION}}  (R/G/F)
    T-01-02-TF: Error test refactoring

  T-01-03: [エッジケース] {{SCENARIO_EDGE_BEHAVIOR}}
    T-01-03-01: {{CASE_EDGE_DESCRIPTION}}  (R/G/F)
    T-01-03-TF: Edge case test refactoring

  <!-- Optional: add only when the target has state transitions -->
  T-01-04: [FN確認] Turns RED when the implementation is broken
    T-01-04-01: {{CASE_FN_DESCRIPTION}}  (R/G/F)
    T-01-04-TF: False-negative check test refactoring

  <!-- Optional: add only when the target has state-dependent behavior -->
  T-01-05: [状態遷移] {{SCENARIO_STATE_BEHAVIOR}}
    T-01-05-01: {{CASE_STATE_DESCRIPTION}}  (R/G/F)
    T-01-05-TF: State transition test refactoring

  T-01-CF: Implementation code refactoring
```

---

## 3. Implementation Checklist

### T-01-01: [正常] {{SCENARIO_BEHAVIOR_1}}

#### T-01-01-01 — {{CASE_DESCRIPTION}}

| Input               | Expected               |
| ------------------- | ---------------------- |
| `{{INPUT_EXAMPLE}}` | `{{EXPECTED_EXAMPLE}}` |

- [ ] **[T-01-01-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_EXAMPLE}})`. Confirm that it fails
- [ ] **[T-01-01-01-G] Green** : Write the minimum implementation that makes the test pass
- [ ] **[T-01-01-01-F] Refactor** : Clean up the implementation and confirm that the tests still pass

#### T-01-01-TF — {{SCENARIO_BEHAVIOR_1}} Test Refactoring

> Do this after all Cases of T-01-01 are done

- [ ] **[T-01-01-TF] Test Refactor**: Remove duplicated and redundant test cases. Improve readability

---

### T-01-02: [異常] {{SCENARIO_ERROR_BEHAVIOR}}

#### T-01-02-01 — {{CASE_ERROR_DESCRIPTION}}

| Input                     | Expected                     |
| ------------------------- | ---------------------------- |
| `{{INPUT_ERROR_EXAMPLE}}` | `{{EXPECTED_ERROR_EXAMPLE}}` |

- [ ] **[T-01-02-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_ERROR_EXAMPLE}})`. Confirm that it fails
- [ ] **[T-01-02-01-G] Green** : Implement the error handling and confirm that the test passes
- [ ] **[T-01-02-01-F] Refactor** : Clean up the error handling implementation

#### T-01-02-TF — Error Test Refactoring

> Do this after all Cases of T-01-02 are done

- [ ] **[T-01-02-TF] Test Refactor**: Remove duplicated and redundant error test cases. Improve readability

---

### T-01-03: [エッジケース] {{SCENARIO_EDGE_BEHAVIOR}}

#### T-01-03-01 — {{CASE_EDGE_DESCRIPTION}}

| Input                    | Expected                    |
| ------------------------ | --------------------------- |
| `{{INPUT_EDGE_EXAMPLE}}` | `{{EXPECTED_EDGE_EXAMPLE}}` |

- [ ] **[T-01-03-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_EDGE_EXAMPLE}})`. Confirm that it fails
- [ ] **[T-01-03-01-G] Green** : Confirm that the edge case is handled correctly
- [ ] **[T-01-03-01-F] Refactor** : Clean up the edge case handling

#### T-01-03-TF — Edge Case Test Refactoring

> Do this after all Cases of T-01-03 are done

- [ ] **[T-01-03-TF] Test Refactor**: Remove duplicated and redundant edge case tests. Improve readability

---

### T-01-CF — Implementation Code Refactoring

> Do this after all Scenarios (T-01-01 to T-01-03) are done

- [ ] **[T-01-CF] Code Refactor**: Review all the implementation code. Remove duplication, improve names, and optimize the structure. Confirm that all tests still pass

---

## 4. Task ID Mapping

| Task ID    | Category                            | Input                     | Expected                     |
| ---------- | ----------------------------------- | ------------------------- | ---------------------------- |
| T-01-01-01 | Normal                              | `{{INPUT_EXAMPLE}}`       | `{{EXPECTED_EXAMPLE}}`       |
| T-01-01-TF | Normal (test cleanup)               | —                         | Test optimization            |
| T-01-02-01 | Error                               | `{{INPUT_ERROR_EXAMPLE}}` | `{{EXPECTED_ERROR_EXAMPLE}}` |
| T-01-02-TF | Error (test cleanup)                | —                         | Test optimization            |
| T-01-03-01 | Edge case                           | `{{INPUT_EDGE_EXAMPLE}}`  | `{{EXPECTED_EDGE_EXAMPLE}}`  |
| T-01-03-TF | Edge (test cleanup)                 | —                         | Test optimization            |
| T-01-04-01 | False-negative check (optional)     | `{{INPUT_EXAMPLE}}`       | Turns RED                    |
| T-01-04-TF | False-negative check (test cleanup) | —                         | Test optimization            |
| T-01-05-01 | State transition (optional)         | `{{INPUT_STATE_EXAMPLE}}` | `{{EXPECTED_STATE_EXAMPLE}}` |
| T-01-05-TF | State transition (test cleanup)     | —                         | Test optimization            |
| T-01-CF    | Implementation code cleanup         | —                         | Implementation optimization  |

---

## Source

Only a `T-` item has this section. Each value is the output of `case-hashes.sh`. It is used to compare with `tasks.md`.

| Case ID    | Hash                |
| ---------- | ------------------- |
| T-01-01-01 | {{CASE_HASH}}       |
| T-01-02-01 | {{CASE_ERROR_HASH}} |
| T-01-03-01 | {{CASE_EDGE_HASH}}  |

---

## Progress

The `state:` value moves in the order `todo` → `red` → `green` → `done`. The initial value is `todo`.
Check only the `done` rows with `[x]`. All other rows are `[ ]`.
`changed` at the end of a row marks a Case to redo after a change in `tasks.md`.

- [ ] [T-01-01-01] testCase1: {{CASE_DESCRIPTION}} state: todo
- [ ] [T-01-02-01] testCase2: {{CASE_ERROR_DESCRIPTION}} state: todo
- [ ] [T-01-03-01] testCase3: {{CASE_EDGE_DESCRIPTION}} state: todo

### Changed Files

Before you edit a file, append it as a `- <path>` line.
Do this for each file that the implementation creates, changes, or deletes.

### Case Log

Append 1 row for each completed Case.

| Case ID | RED | GREEN | REFACTOR |
| ------- | --- | ----- | -------- |

---

<!--
Task ID Format: <T or N>-<Target>-<Scenario>-<Case>[-Phase]

Levels:
  Target   (T-01)        : function or class under test
  Scenario (T-01-01)     : specification behavior group
  Case     (T-01-01-01)  : concrete input-output example
  Phase    (-R/-G/-F)    : BDD cycle phase (checklist items only)

Special suffixes:
  -TF  = Test Refactor  (after all Cases in a Scenario are done)
  -CF  = Code Refactor  (after all Scenarios of the Target in this checklist are done)
-->

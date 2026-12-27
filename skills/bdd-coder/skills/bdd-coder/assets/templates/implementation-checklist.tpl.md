---
title: "Implementation Checklist"
source: "natural-language instruction"
status: Active
created: "{{ YYYY-MM-DD HH:MM:SS }}"
---

<!-- markdownlint-disable line-length -->

> Derived from a natural-language implementation request.
> Each test case expands into Red-Green-Refactor check items with unique task IDs.

---

## 1. Overview

### 1.1 Task Hierarchy

| Level    | ID Format    | Definition                                                           |
| -------- | ------------ | -------------------------------------------------------------------- |
| Target   | `T-01`       | Function or class under test                                         |
| Scenario | `T-01-01`    | Specification behavior group (e.g. "Trim whitespace")                |
| Case     | `T-01-01-01` | Concrete input-output example (e.g. `" Alice "` → `"Hello, Alice!"`) |

### 1.2 BDD Cycle Legend

| Phase         | Mark  | Meaning                                                  |
| ------------- | ----- | -------------------------------------------------------- |
| Red           | `-R`  | Write the test first and confirm it fails                |
| Green         | `-G`  | Write the minimum implementation that passes             |
| Refactor      | `-F`  | Clean up the implementation without changing behavior    |
| Test Refactor | `-TF` | Optimize tests after all Cases in the Scenario are done  |
| Code Refactor | `-CF` | Optimize code after all Scenarios in the Target are done |

---

## 2. Task Structure

```text
T-01: {{TEST_TARGET_NAME}}
  T-01-01: [Normal] {{SCENARIO_BEHAVIOR_1}}
    T-01-01-01: {{CASE_DESCRIPTION}}  (R/G/F)   ← one Case per equivalence class
    T-01-01-TF: Scenario test refactoring

  T-01-02: [Error] {{SCENARIO_ERROR_BEHAVIOR}}
    T-01-02-01: {{CASE_ERROR_DESCRIPTION}}  (R/G/F)
    T-01-02-TF: Error test refactoring

  T-01-03: [Edge] {{SCENARIO_EDGE_BEHAVIOR}}
    T-01-03-01: {{CASE_EDGE_DESCRIPTION}}  (R/G/F)
    T-01-03-TF: Edge case test refactoring

  <!-- Optional: add only if the target has state transitions -->
  T-01-04: [FN check] Turns RED when the implementation is broken
    T-01-04-01: {{CASE_FN_DESCRIPTION}}  (R/G/F)
    T-01-04-TF: FN check test refactoring

  <!-- Optional: add only if the target has state-dependent behavior -->
  T-01-05: [State] {{SCENARIO_STATE_BEHAVIOR}}
    T-01-05-01: {{CASE_STATE_DESCRIPTION}}  (R/G/F)
    T-01-05-TF: State test refactoring

  T-01-CF: Implementation code refactoring
```

---

## 3. Implementation Checklist

### T-01-01: [Normal] {{SCENARIO_BEHAVIOR_1}}

#### T-01-01-01 — {{CASE_DESCRIPTION}}

| Input               | Expected               |
| ------------------- | ---------------------- |
| `{{INPUT_EXAMPLE}}` | `{{EXPECTED_EXAMPLE}}` |

- [ ] **[T-01-01-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_EXAMPLE}})`. Confirm it fails.
- [ ] **[T-01-01-01-G] Green** : Write the minimum implementation that passes.
- [ ] **[T-01-01-01-F] Refactor** : Clean up the implementation. Confirm tests still pass.

#### T-01-01-TF — {{SCENARIO_BEHAVIOR_1}} test refactoring

> Run after all Cases of T-01-01 are done

- [ ] **[T-01-01-TF] Test Refactor**: Remove duplication in test cases and improve readability.

---

### T-01-02: [Error] {{SCENARIO_ERROR_BEHAVIOR}}

#### T-01-02-01 — {{CASE_ERROR_DESCRIPTION}}

| Input                     | Expected                     |
| ------------------------- | ---------------------------- |
| `{{INPUT_ERROR_EXAMPLE}}` | `{{EXPECTED_ERROR_EXAMPLE}}` |

- [ ] **[T-01-02-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_ERROR_EXAMPLE}})`. Confirm it fails.
- [ ] **[T-01-02-01-G] Green** : Implement error handling and confirm the test passes.
- [ ] **[T-01-02-01-F] Refactor** : Clean up the error handling.

#### T-01-02-TF — Error test refactoring

> Run after all Cases of T-01-02 are done

- [ ] **[T-01-02-TF] Test Refactor**: Remove duplication in error test cases and improve readability.

---

### T-01-03: [Edge] {{SCENARIO_EDGE_BEHAVIOR}}

#### T-01-03-01 — {{CASE_EDGE_DESCRIPTION}}

| Input                    | Expected                    |
| ------------------------ | --------------------------- |
| `{{INPUT_EDGE_EXAMPLE}}` | `{{EXPECTED_EDGE_EXAMPLE}}` |

- [ ] **[T-01-03-01-R] Red** : Write a test for `{{FUNCTION_NAME}}({{INPUT_EDGE_EXAMPLE}})`. Confirm it fails.
- [ ] **[T-01-03-01-G] Green** : Confirm correct edge case handling.
- [ ] **[T-01-03-01-F] Refactor** : Clean up the edge case handling.

#### T-01-03-TF — Edge case test refactoring

> Run after all Cases of T-01-03 are done

- [ ] **[T-01-03-TF] Test Refactor**: Remove duplication in edge case tests and improve readability.

---

### T-01-CF — Implementation code refactoring

> Run after all Scenarios (T-01-01 to T-01-03) are done

- [ ] **[T-01-CF] Code Refactor**: Review all implementation code. Remove duplication. Improve names and structure. Confirm the Target's tests still pass.

---

## 4. Task ID Mapping

| Task ID    | Category                | Input                     | Expected                     |
| ---------- | ----------------------- | ------------------------- | ---------------------------- |
| T-01-01-01 | Normal                  | `{{INPUT_EXAMPLE}}`       | `{{EXPECTED_EXAMPLE}}`       |
| T-01-01-TF | Normal (test cleanup)   | —                         | Test optimization            |
| T-01-02-01 | Error                   | `{{INPUT_ERROR_EXAMPLE}}` | `{{EXPECTED_ERROR_EXAMPLE}}` |
| T-01-02-TF | Error (test cleanup)    | —                         | Test optimization            |
| T-01-03-01 | Edge                    | `{{INPUT_EDGE_EXAMPLE}}`  | `{{EXPECTED_EDGE_EXAMPLE}}`  |
| T-01-03-TF | Edge (test cleanup)     | —                         | Test optimization            |
| T-01-04-01 | FN check (optional)     | `{{INPUT_EXAMPLE}}`       | Turns RED                    |
| T-01-04-TF | FN check (test cleanup) | —                         | Test optimization            |
| T-01-05-01 | State (optional)        | `{{INPUT_STATE_EXAMPLE}}` | `{{EXPECTED_STATE_EXAMPLE}}` |
| T-01-05-TF | State (test cleanup)    | —                         | Test optimization            |
| T-01-CF    | Code cleanup            | —                         | Code optimization            |

---

## 5. Progress

> Written by the bdd-coder agent. checklist-builder leaves it empty.
> Never edit item text, IDs, or the tables above. Change only item checkboxes (`- [ ]` → `- [x]`) and this section.

### Assertions

<!-- 1 assertion = 1 line. state: todo → red → green → done. On done, mark `- [x]` -->

### Case Log

| Case ID | RED | GREEN | REFACTOR |
| ------- | --- | ----- | -------- |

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
-->

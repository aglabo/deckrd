---
title: "Deckrd Rule: Test Code Guidelines (General)"
description: "Rules for test hierarchy, table-driven tests, test data, test IDs, and file layout"
version: 4.1.0
---

## Deckrd Rule: Test Code Guidelines (General)

TEST documents define what to verify (see [Document Model](deckrd-rule-document-model.md)).
This rule also covers the test code implementing them.

Applies to any language or framework.
Examples use BDD-style `describe`/`it`.
Read them as your equivalent
(`context`/`test`, `Feature`/`Scenario`, table-driven tests, etc.).

## 1. Group and case hierarchy

- Group (like `describe`) = a feature or scenario
- Case (like `it`) = verifies a single behavior only

## 2. Loop position in table-driven tests

**Put the case-generating loop inside the group and outside the case.**

```text
Good
  group "normalize"
    for (input, expected) in cases
      case "normalize({input}) -> {expected}"
        assert normalize(input) == expected

Bad
  group "normalize"
    case "all cases pass"
      for (input, expected) in cases
        assert normalize(input) == expected
```

Embed the case identifier and input/output values in each generated case name.
Embed the identifier per "IDs for table-driven and fixture tests" in [5.1 Format](#51-format).

One assertion on a whole-set property is not a loop inside a case.
Example: zero duplicates in extracted IDs.
Bad means checking per-input expected values in order inside a case.

## 3. Where to define test data

Do not write test data (case arrays, fixtures) inside cases or at file top level.
Define it together in the file's internal helper area.

- Name it as an internal helper. Follow the language convention.
  Examples: leading underscore, `private`, local scope.
- Keep one definition even when multiple groups share it.

Naming: "Naming internal symbols" in [Coding Guidelines](deckrd-rule-coding-guidelines.md).

## 4. Hierarchy and category labels

The canonical structure is bdd-coder's: target → Given → When → Then → case.

| Level  | Content                      | Name example                                                          |
| ------ | ---------------------------- | --------------------------------------------------------------------- |
| Target | Function or class under test | `<group ID>: getInstance`                                             |
| Given  | Precondition                 | `Given: no instance exists`                                           |
| When   | Operation                    | `When: getInstance is called twice`                                   |
| Then   | Expected result and task     | `Then: [T-01-02] - returns one instance`                              |
| Case   | A single behavior            | `[Normal] <test case ID>: the second call returns the same reference` |

The target-level group declares the group ID.

Given, When, and Then groups have no ID (see [5. Test IDs](#5-test-ids)).

**Always write the task ID in square brackets**.
A bare `T-01-02` after a space is read as a group ID, and the ID check fails.

| Category                  | Case name prefix |
| ------------------------- | ---------------- |
| 正常系 (Normal)           | `[Normal]`       |
| 異常系 (Error)            | `[Error]`        |
| エッジケース (Edge cases) | `[Edge]`         |

```text
group "T-CFG-GI: getInstance"                      -- target (declares the group ID)
  group "Given: no instance exists"
    group "When: getInstance is called twice"
      group "Then: [T-01-02] - returns one instance"
        case "[Normal] T-CFG-GI-01: returns the same reference"
```

In `go`, every `t.Run(` line needs an ID.
Write Given, When, and Then in the case title instead of separate groups.

## 5. Test IDs

Do not mix up the 2 layers.

| Layer         | ID format  | Declared in                         | Referenced by                    |
| ------------- | ---------- | ----------------------------------- | -------------------------------- |
| TEST document | `TEST-XXX` | frontmatter of `test-NNN-<slug>.md` | Design chain, commit body        |
| Test code     | `T-...`    | Group and case names in test code   | Test results, TEST document body |

- [Document Model](deckrd-rule-document-model.md) is canonical for assigning `TEST-XXX`.
- The Test ID in a commit body is `TEST-XXX`, not a test code ID.
- One `TEST-XXX` bundles multiple test IDs.

The rules below cover test code IDs.

### 5.1 Format

The unit of ID assignment is the group ID.

The test case ID is only a sequence within it.
Assign IDs when writing the test.

```text
group ID        T-<scope>-<target>
test case ID    T-<scope>-<target>-<seq>[-<branch>]
```

| Segment  | Content                                      | Unique within              |
| -------- | -------------------------------------------- | -------------------------- |
| `scope`  | `test_scope` declared by the module          | Whole declaring repository |
| `target` | Abbreviation of the function or class tested | Whole declaring repository |
| `seq`    | `01`-`99`, then `100` and higher             | Within the group           |
| `branch` | 2-digit zero-padded                          | Within the group           |

- `scope`: 2-4 uppercase letters or digits (convention; the ID check ignores length).
- `target`: uppercase letters or digits.
- `seq` of 3 or more digits has no leading zero (`100`, not `0100`).
  After a `target` that is a number of 2 or more digits, it is read as a too-long branch.
  The ID is then a group ID.
  With a `branch`, it is a case ID (`T-ABC-10-100-01`).
- Do not end a group ID of three or more segments with a number of `100` or higher.
  `T-API-ERR-404` is read as a case ID. `T-API-404` is still a group ID.
- Digits help resolve a clash with an existing abbreviation (e.g. `T-CF2-GI2`).
- **Start the target-level group name with the group ID:** `<group ID>: <name>`
- **Always start the case name, after the category prefix, with the test case ID.**
- Write a declaration on one line.
  Start with the keyword, then the title string literal containing the ID.

  Exception: the title literal may start on the next line only for these:

  - `it(` / `test(` in `ts`/`js`
  - `test(` / `testWidgets(` in `dart`

  Conditions: bdd-coder's `references/test-id-check-syntax.md`.
- Table-driven tests may use `it.each` / `test.each` (`ts` / `js`) or `forEach`.
  In them, and in loops, end the written ID with `-`.
  Then add the branch variable
  (`T-CFG-GI-03-%s`, `T-CFG-GI-03-${branch}`).
- Do not use other derived forms such as `it.skip` or `it.only.each`; their IDs are not checked.

```text
group "T-CFG-GI: getInstance"
  case "[Normal] T-CFG-GI-01: two gets return the same reference"
```

#### IDs for table-driven and fixture tests

Embed up to the sequence statically.
Expand only the branch with a variable.

Do not expand the whole ID with a variable: scripts cannot check IDs absent from source.

```text
Good
  for (branch, input, expected) in cases
    case "[Normal] T-CFG-GI-03-{branch}: normalize({input}) -> {expected}"

Bad
  for (id, input, expected) in cases
    case "[Normal] {id}: normalize({input}) -> {expected}"
```

- One table takes one sequence number, used by no other case or table.
- Branch numbers: 2-digit zero-padded, distinct per row.
- Uniqueness is guaranteed up to the sequence.
- Branch presence is checked. Duplicate branch values are not.
  Only variable-expanded branches are unchecked. Duplicate literal IDs are errors.
- The presence check tests the written ID's form, not that a variable follows the trailing `-`.

  ```text
  outside loops                 : T-([A-Z0-9]+-)+[A-Z0-9]+-?   trailing - optional
  inside loops (ts/js/dart for) : T-([A-Z0-9]+-)+[A-Z0-9]+-    trailing - required
  ```

- A test case ID, minus any trailing `-`, ends with the sequence (and branch).
  Alphanumerics and `-` right after a `-` are read as part of the ID.
- The check recognizes only certain loop styles.
  See bdd-coder's `references/test-id-check-syntax.md`:
  "Loop blocks" and "Loop branch check".

One target may be verified in multiple layers.
Give each layer a different abbreviation
(e.g. unit `GI`, integration `GII`, functional `GIF`).
**The whole `target` spelling is one abbreviation.** `CINI` is one word, not `CIN` + `I`.

### 5.2 Modules declare the scope

A module declares its own `scope`.

Test IDs derive from it.
No need to search all tests for unused scopes.

The declaration is in the module's `workspaces/module/module.md`
(see [Document Model](deckrd-rule-document-model.md)).

```yaml
---
title: normalize
test_scope: NC
owns:
  - src/normalize/**
---
```

| Field        | Required | Content                                                                 |
| ------------ | -------- | ----------------------------------------------------------------------- |
| `test_scope` | Yes      | First segment of test IDs. Unique within the declaring repository.      |
| `owns`       | Yes      | Roots of source and tests this module owns (globs and multiple allowed) |

Do not omit `owns`: it decides which `scope` a test belongs to.
`test_scope` and `owns` are conventions. The test ID check does not read `module.md`.

In the body, write the module overview and assigned `target` abbreviations.
Do not write a ledger of sequence numbers.

Derive them from actual tests ([6. Machine check of test IDs](#6-machine-check-of-test-ids)).

Write abbreviations as this 2-column table under the heading "Test target abbreviations".
The legacy heading `## テスト対象の略語` is also accepted.
The abbreviation check reads the heading and columns. Do not change the format.

```markdown
## Test target abbreviations

| Abbreviation | Target        |
| ------------ | ------------- |
| `GI`         | `getInstance` |
```

- Abbreviations are unique across the declaring repository.
  Do not declare in a new `module.md` another module's abbreviation.
  On a clash, add a digit (`GI` → `GI2`).
- **List each abbreviation the tests use, as spelled, one per row** (`GI` and `GII` are two rows).
  Do not merge spellings into one row ([5.1](#51-format)).

### 5.3 Repositories without modules

Without the Deckrd module structure, keep one declaration table for the repository.
Each row corresponds to one `module.md`, with the same fields.

| `test_scope` | Target         | `owns`          |
| ------------ | -------------- | --------------- |
| `LIB`        | Shared library | `src/libs/**`   |
| `CFG`        | Config classes | `src/config/**` |

Only the declaration location differs.
The abbreviation check reads `module.md` tables, so it does not apply here.

### 5.4 Scope of uniqueness

**Never assign the same test ID to two or more declarations**, even across test types.

| Rule                    | Content                                                                             | Check              |
| ----------------------- | ----------------------------------------------------------------------------------- | ------------------ |
| ID uniqueness           | Declare no group ID or test case ID twice in the repository                         | ID check           |
| Case membership         | A test case ID starts with the group ID declared most recently above it in the file | ID check           |
| Abbreviation uniqueness | `target` abbreviations are unique within the project                                | Abbreviation check |

- Use the module's `test_scope` as `scope` (not machine checked).
- Decide `target` per function or class under test, not per file.
- **Only one group corresponds to one `target`.**
- Referencing another file's test ID in a doc comment is fine.
  "Assign" means only IDs in group and case names.

## 6. Machine check of test IDs

Do not hand-maintain prefix lists or ID ledgers. Derive them from code.

| Check              | Content                                                                   | Reads       | When                         |
| ------------------ | ------------------------------------------------------------------------- | ----------- | ---------------------------- |
| ID check           | ID presence, case membership, ID uniqueness, branch presence inside loops | Test files  | After writing tests          |
| Abbreviation check | Abbreviations are unique within the project                               | `module.md` | After adding an abbreviation |

- In bdd-coder, use `check-test-ids.sh` (ID check) and `check-test-abbrs.sh` (abbreviation check).
  Usage: bdd-coder's `references/test-id-check.md` and `references/test-abbr-check.md`.
- bdd-coder runs both checks in its quality gate.
  When you edit `module.md` by hand, run the abbreviation check yourself.
- With other means too, extract only from declaration lines (including wrapped title lines).
  Match IDs as whole tokens.
- Fail if extraction yields 0 results. Do not discard standard error output.

## 7. Test file order

Order a test file in these sections, in this fixed order, marked by separator comments.
Separate groups with 1 blank line.

| Order | Section          | Content                                                          |
| ----- | ---------------- | ---------------------------------------------------------------- |
| 1     | Test foundation  | Import test framework, assertions, mocks                         |
| 2     | Test target      | Import functions, classes, constants under test                  |
| 3     | Helpers          | Import helper functions and shared libraries needed to verify    |
| 4     | Internal helpers | Define constants, types, functions, stubs used only in this file |
| 5     | Test body        | Define test groups                                               |

- Order sections 1-3 imports this way.
- If types, constants, and stubs mix, split into sub-blocks with a 1-line comment.
- Split section 4 into `constants` / `types` / `functions` sub-blocks.
- Existing Japanese separator labels are also accepted.
- You may omit unneeded sections and sub-blocks.

```text
--- test foundation ---
--- test target ---
--- helpers ---
  # constants
  # types
--- internal helpers ---
  # constants
  # types
  # functions
--- test body ---
```

## 8. Doc comments for internal helpers

Document internal helper symbols with the language's doc comment syntax.

| Target          | Length                                   | Content                                          |
| --------------- | ---------------------------------------- | ------------------------------------------------ |
| Constant / stub | 1 line                                   | Meaning of the value and which cases use it      |
| Function        | Multiple lines (state args and return)   | Role, assumed state, args, return value          |
| Class           | 3 places: body, constructor, each method | What the mock replaces, result of each operation |

Also add doc comments to test groups.

| Level    | Length         | Content                                           |
| -------- | -------------- | ------------------------------------------------- |
| Target   | Multiple lines | Responsibility of the target                      |
| Function | Multiple lines | Responsibility of the function, scenario overview |
| Category | 1 line         | What the category means (optional)                |

**Do not write assigned test ID ranges in comments.**
Sequences derive from code ([5.2](#52-modules-declare-the-scope)).

## 9. Test file names

```text
<target name>.<test type>.<test file extension>
```

| Test type   | Scope verified                              |
| ----------- | ------------------------------------------- |
| unit        | A single function or class                  |
| functional  | Behavior per feature                        |
| integration | Combination of multiple modules             |
| e2e         | The whole flow from entry to exit           |
| system      | The whole including the runtime environment |

Example: `period-filter.unit.spec.<ext>`

Follow project convention for test type locations.

## Common Rationalizations

| Excuse                                                            | Rebuttal                                                                                                                                                |
| ----------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Merging into one case makes tests faster to write                 | On failure you cannot tell which behavior broke, and debugging takes longer than writing did                                                            |
| A loop works inside a case too                                    | It runs, but stops at the first failure and leaves the rest unverified. Coverage is lost                                                                |
| Test data is easier to read near where it is used                 | The same data gets duplicated, one copy gets updated, and they silently diverge                                                                         |
| I can assign test IDs all at once later                           | Assigning later means redoing the collision check against existing IDs. Assign when writing                                                             |
| The case names have IDs, so group names are unnecessary           | The group is the unit of numbering. Without a group name, the scope of the sequence collision check is undefined                                        |
| Putting IDs in the table `id` column keeps them in one place      | IDs absent from the source cannot be machine-checked for uniqueness. Write up to the sequence number statically; make only the branch number a variable |
| The last letter of an abbreviation is the layer, so I can drop it | Guessing from spelling wrongly splits `CINI` into `CIN` + `I`. The whole spelling is one abbreviation                                                   |

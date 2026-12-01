---
title: "Deckrd Rule: Test Code Guidelines (General)"
description: "Rules for test hierarchy, table-driven tests, test data, test IDs, and file structure"
version: 4.0.0
---

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/max-comma,
  ja-technical-writing/ja-no-mixed-period,
  -->

## Deckrd Rule: Test Code Guidelines (General)

TEST is an artifact of the design chain. The TEST document defines what is verified
(see [Document Model](deckrd-rule-document-model.md)), and the structure of the test code that
implements it also has rules.

These rules apply to any language and test framework. For explanation, BDD-style
`describe`/`it` is used below. Read it as the equivalent syntax of each language, such as
`context`/`test`, `Feature`/`Scenario`, or table-driven tests.

## 1. Hierarchy Principle for Groups and Cases

- Group (equivalent of `describe`) = a set of a feature or scenario
- Case (equivalent of `it`) = verifies only a single behavior

If one case verifies multiple behaviors together, the test name cannot identify which behavior
broke when it fails.

## 2. Loop Position in Table-Driven Tests

**Put the loop that generates cases inside the group and outside the case.**

```text
Good — the loop generates cases (a failed case can be identified by name)

  group "normalize"
    for (input, expected) in cases
      case "normalize({input}) -> {expected}"
        assert normalize(input) == expected

Bad — loops inside the case (you cannot tell which input failed)

  group "normalize"
    case "all cases pass"
      for (input, expected) in cases
        assert normalize(input) == expected
```

Embed the case identifier and the input and output values in the name of each generated case.
For how to embed the identifier, follow "IDs for Table-Driven and Fixture Tests" in [5.1 Format](#51-format).

An assertion that compares a property of the whole set at once (example: zero duplicates in the extracted
ID list) does not count as a loop inside the case. The Bad example means a form that checks the expected
value for each input one by one inside the case.

## 3. Where to Define Test Data

Do not write test data (case arrays, fixtures) directly inside a test case or at the top level of a
file. Define it together in the internal helper area of the test file.

- Make it clear from the name that it is an internal helper
  (follow the language's convention. Examples: leading underscore, `private`, local scope)
- Even when multiple groups reference the same data, keep the definition in one place

Name internal helpers according to 「内部シンボルの命名」 (Naming internal symbols) in the
[Coding Guidelines](deckrd-rule-coding-guidelines.md).

## 4. Hierarchy and Category Labels

Tests have 4 levels, in the order Given → When → Then → case.

| Level | Content                                         | Name example                                         |
| ----- | ----------------------------------------------- | ---------------------------------------------------- |
| Given | The class or function under test, and its state | `Given: <グループ ID>: getInstance`                  |
| When  | The action or input                             | `When: 2 回取得する`                                 |
| Then  | The expected result                             | `Then: 同一のインスタンスになる`                     |
| Case  | A single behavior                               | `[Normal] <テストケース ID>: 2 回目は同一参照を返す` |

(`<グループ ID>` = group ID, `<テストケース ID>` = test case ID)

**The Given group declares the group ID.** When and Then groups have no ID
(see [5. Test IDs](#5-test-ids)).
A target has only one group ID. When one target needs several Given groups, put them inside one group named
`<グループ ID>: <名前>` (`<名前>` = name) that declares the ID. The Given groups inside it have no ID.

There are 3 categories, and the matching prefix goes at the start of the case name.

| Category                  | Case name prefix |
| ------------------------- | ---------------- |
| 正常系 (normal cases)     | `[Normal]`       |
| 異常系 (error cases)      | `[Error]`        |
| エッジケース (edge cases) | `[Edge]`         |

```text
group "Given: T-CFG-GI: getInstance"     -- Given (declares the group ID)
  group "When: 2 回取得する"             -- When
    group "Then: 同一のインスタンスになる" -- Then
      case "[Normal] T-CFG-GI-01: 2 回の取得は同一参照を返す"
  group "When: 不正な設定で取得する"
    group "Then: 設定エラーになる"
      case "[Error] T-CFG-GI-04: 不正な設定 -> 設定エラーを送出する"
```

## 5. Test IDs

IDs related to tests have 2 layers. Do not confuse them.

| Layer         | ID format  | Declared in                             | Referenced by                        |
| ------------- | ---------- | --------------------------------------- | ------------------------------------ |
| TEST document | `TEST-XXX` | Frontmatter of `test-NNN-<slug>.md`     | Design chain, commit body            |
| Test code     | `T-...`    | Group names and case names in test code | Test run results, TEST document body |

For `TEST-XXX` numbering, the [Document Model](deckrd-rule-document-model.md) is correct.
The Test ID that a commit body references is `TEST-XXX`, not the test ID of this section.
One `TEST-XXX` bundles multiple test IDs.

The rules for test IDs in test code are shown below.

### 5.1 Format

A test ID has 2 levels: group ID and test case ID.
**The unit of numbering is the group ID; the test case ID is only a sequence number within it.**

```text
Group ID          T-<scope>-<target>
Test case ID      T-<scope>-<target>-<連番>[-<枝番>]
```

(`<連番>` = sequence number, `<枝番>` = branch number)

| Segment                        | Content                                          | Uniqueness range               |
| ------------------------------ | ------------------------------------------------ | ------------------------------ |
| `scope`                        | The `test_scope` that the module declares        | The whole declaring repository |
| `target`                       | Abbreviation of the function or class under test | The whole declaring repository |
| Sequence number, branch number | Zero-padded to 2 digits                          | Within the group               |

- `scope` is 2 to 4 uppercase alphanumeric characters (this is a convention; the ID check does not check the length)
- `target` is uppercase alphanumeric
- Digits may be used in `scope` and `target` (example: `T-CF2-GI2`).
  Use this to resolve a case where an abbreviation duplicates an existing one
- **Put the group ID in the name of the group that declares it** (see [4](#4-hierarchy-and-category-labels)).
  The format is `Given: <グループ ID>: <名前>`, or `<グループ ID>: <名前>` for a group that wraps several Given groups
- **Always embed the test case ID at the start of the case name.** Put it right after the category prefix
- **Write a declaration on one line.** Put the keyword at the start of the line, followed immediately by the title
  string literal, and include the ID in the title.
  As an exception, only for `it(` / `test(` in `ts` and `js`, and `test(` / `testWidgets(` in `dart`, the title string
  literal may start on the next line
  (the conditions are defined by `references/test-id-check-syntax.md` of bdd-coder)
- Do not use derived forms such as `it.each`; write table-driven tests with a loop and branch numbers. IDs in derived
  forms are not covered by the machine check

```text
group "Given: T-CFG-GI: getInstance"
  case "[Normal] T-CFG-GI-01: 2 回の取得は同一参照を返す"
```

#### IDs for Table-Driven and Fixture Tests

In table-driven and fixture tests, **embed statically up to the sequence number, and expand only the branch number with
a variable.**
Do not expand the whole ID with a variable. If the ID does not appear in the source, a script cannot check uniqueness.

```text
Good — literal up to the sequence number; only the branch number is a variable
  for (branch, input, expected) in cases
    case "[Normal] T-CFG-GI-03-{branch}: normalize({input}) -> {expected}"

Bad — the whole ID is a variable (the ID cannot be extracted from the source)
  for (id, input, expected) in cases
    case "[Normal] {id}: normalize({input}) -> {expected}"
```

- One table takes one sequence number. Another case or another table must not use the same sequence number
- Branch numbers are zero-padded to 2 digits, and each table row gets a different value
- Uniqueness is guaranteed by the ID up to the sequence number. **The presence of the branch number is checked, but
  duplicate values are not checked.**
  The values not checked for duplication are branch numbers expanded by variables; duplicate IDs written with fixed
  values are errors
- The presence check confirms that the ID as written has the following form. It does not check whether a variable
  follows the trailing `-`

  ```text
  Outside loops                    : T-([A-Z0-9]+-)+[A-Z0-9]+-?   the trailing - is optional
  Inside loops (ts, js, dart for)  : T-([A-Z0-9]+-)+[A-Z0-9]+-    the trailing - is required
  ```

- A test case ID, excluding the trailing `-`, ends with the sequence number (and branch number).
  Alphanumerics and `-` right after a `-` are read as part of the ID
- There are limits on the loop syntax the check can recognize
  (defined by "Loop blocks" and "Loop branch check" in `references/test-id-check-syntax.md` of bdd-coder)

When you verify the same target at multiple layers, assign a different abbreviation to each layer
(example: `GI` for unit, `GII` for integration, `GIF` for functional).
**The whole spelling of `target` is one abbreviation.** Do not split off the last character as a layer
mark. `CINI` is one word, `CINI`, not `CIN` + `I`.

### 5.2 Modules Declare the Scope

Do not search all tests to see whether a `scope` is unused every time you write one.
**A module declares its own `scope`, and test IDs are derived from that declaration.**

The module's `workspaces/module/module.md` holds the declaration
(for its location, see [Document Model](deckrd-rule-document-model.md)).

```yaml
---
title: normalize
test_scope: NC
owns:
  - src/normalize/**
---
```

| Field        | Required | Content                                                                           |
| ------------ | -------- | --------------------------------------------------------------------------------- |
| `test_scope` | Required | The first segment of the test ID. Unique within the declaring repository          |
| `owns`       | Required | Roots of the sources and tests this module owns (globs allowed, multiple allowed) |

Do not omit `owns`. If ownership cannot be looked up, you cannot decide which `scope` to write a test with.
`test_scope` and `owns` are conventions; the test ID check does not read `module.md`.

In the body, write the module overview and the mapping of assigned `target` abbreviations
(example: `GI = getInstance`). **Do not write a ledger of sequence numbers.**
Derive sequence numbers from the actual code ([6. Machine Checks for Test IDs](#6-machine-checks-for-test-ids)).

Write the abbreviation mapping as the following 2-column table under the heading 「テスト対象の略語」.
The abbreviation check reads the heading and columns, so do not change the format.

```markdown
## テスト対象の略語

| 略語 | 対象          |
| ---- | ------------- |
| `GI` | `getInstance` |
```

**Abbreviations are unique across the whole declaring repository.** Do not use, in a new `module.md`,
an abbreviation already declared in another module's abbreviation table. If it duplicates, add a digit to make a
different spelling (`GI` → `GI2`).

**In the table, write each abbreviation that tests use, one per line, with its exact spelling.** If you use `GI` for
unit and
`GII` for integration, the table has 2 rows, `GI` and `GII`. Do not break down spellings and
merge them into one row ([5.1](#51-format)).

### 5.3 Repositories Without Modules

A repository that does not use the Deckrd module structure keeps one declaration table for the repository.
The meaning of the fields is the same as in `module.md`, and a row corresponds to one `module.md`.

| `test_scope` | Target              | `owns`          |
| ------------ | ------------------- | --------------- |
| `LIB`        | Shared library      | `src/libs/**`   |
| `CFG`        | Configuration class | `src/config/**` |
| `CLI`        | Command-line input  | `src/cli/**`    |

Only the location of the declaration differs; the rules that follow are the same as with module.md.
The abbreviation check reads the abbreviation table in `module.md`, so it does not apply to such a repository.

### 5.4 Uniqueness Range

**Do not assign the same test ID to two or more declarations.** The same constraint applies even when the
test types differ. The purpose of this rule is that the ID alone identifies a test uniquely.

Keep the following 3 rules.

| Rule                    | Content                                                                                   | Check              |
| ----------------------- | ----------------------------------------------------------------------------------------- | ------------------ |
| ID uniqueness           | Neither a group ID nor a test case ID is declared twice in the repository                 | ID check           |
| Case membership         | A test case ID starts with the group ID declared most recently before it in the same file | ID check           |
| Abbreviation uniqueness | The `target` abbreviation is unique within the project                                    | Abbreviation check |

Use the module's `test_scope` for `scope`. This correspondence is not machine-checked.

Decide `target` per function or class under test, not per file.
**Only one group corresponds to one `target`.** Multiple groups cannot claim the same `target`.

It is fine to reference test IDs of other files from documentation comments.
"Assignment" here means only the IDs written in group names and case names.

## 6. Machine Checks for Test IDs

Do not maintain a prefix list or ID ledger by hand. Derive them from the actual code.
This principle follows the same idea as duplicate detection in the [Document Model](deckrd-rule-document-model.md).
This section defines only the points specific to test IDs.

| Check              | Content                                                                      | Reads       | When to run                  |
| ------------------ | ---------------------------------------------------------------------------- | ----------- | ---------------------------- |
| ID check           | ID presence, case membership, ID uniqueness, branch number presence in loops | Test files  | After writing tests          |
| Abbreviation check | Abbreviations are unique within the project                                  | `module.md` | After adding an abbreviation |

- In bdd-coder, use `check-test-ids.sh` for the ID check and `check-test-abbrs.sh` for the abbreviation check.
  Their usage is defined by `references/test-id-check.md` and `references/test-abbr-check.md` of bdd-coder
- When you check by other means, also limit extraction to declaration lines (including the title line for wrapped
  declarations), and match IDs as whole tokens
- Zero extracted items is a failure. Do not discard standard error output

## 7. Test File Section Order

A test file arranges 5 sections, marked by separator comments, in a fixed order.
Separate groups with one blank line.

| Order | Section                          | Content                                                                      |
| ----- | -------------------------------- | ---------------------------------------------------------------------------- |
| 1     | テスト基盤 (test infrastructure) | Imports of the test framework, assertions, and mocks                         |
| 2     | テスト対象 (test target)         | Imports of the functions, classes, and constants under test                  |
| 3     | ヘルパー (helpers)               | Imports of auxiliary functions and shared libraries needed for verification  |
| 4     | 内部ヘルパー (internal helpers)  | Definitions of constants, types, functions, and stubs used only in this file |
| 5     | テスト本体 (test body)           | Test group definitions                                                       |

- In sections 1 to 3, put the language's import syntax (equivalent of import) in this order
- When types, constants, and stubs are mixed, split them into sub-blocks with a one-line comment
- Split section 4 into `定数` (constants) / `型` (types) / `関数` (functions) sub-blocks
- Unneeded sections and sub-blocks may be omitted

```text
--- テスト基盤 ---
  assertions / test group and case definitions / mocks

--- テスト対象 ---
  functions and classes under test

--- ヘルパー ---
  auxiliary functions
  # 定数
  # 型

--- 内部ヘルパー ---
  # 定数
  # 型
  # 関数

--- テスト本体 ---
  group "..."
```

## 8. Documentation Comments for Internal Helpers

Describe internal helper symbols with the language's documentation comment syntax.
If the purpose of a helper is unclear, existing helpers get reimplemented.

| Target           | Length                                             | What to write                                            |
| ---------------- | -------------------------------------------------- | -------------------------------------------------------- |
| Constants, stubs | 1 line                                             | The meaning of the value and which cases use it          |
| Functions        | Multiple lines (state arguments and return values) | Role, assumed state, arguments, return value             |
| Classes          | 3 places: the class, the constructor, each method  | What the mock replaces, and the result of each operation |

Also add documentation comments to test groups.

| Level    | Length         | What to write                                                                |
| -------- | -------------- | ---------------------------------------------------------------------------- |
| Target   | Multiple lines | The responsibility of the target                                             |
| Function | Multiple lines | The responsibility of the function and an overview of the verified scenarios |
| Category | 1 line         | What the category means (may be omitted)                                     |

**Do not write the range of assigned test IDs in comments.** The group name declares the group ID,
and sequence numbers are derived from the actual code ([5.2](#52-modules-declare-the-scope)).
A range written in a comment stops being updated and silently diverges from the actual code.

## 9. Test File Names

```text
<テスト対象名>.<テスト種別>.<テストファイルの拡張子>
```

(`<テスト対象名>` = test target name, `<テスト種別>` = test type, `<テストファイルの拡張子>` = test file extension)

Use the following 5 test types.

| Test type   | Verified range                                 |
| ----------- | ---------------------------------------------- |
| unit        | A single function or class                     |
| functional  | Behavior per function                          |
| integration | Combination of multiple modules                |
| e2e         | A series of flows from entry to exit           |
| system      | The whole, including the execution environment |

```text
period-filter.unit.spec.<ext>
parse-session.functional.spec.<ext>
find-sessions.integration.spec.<ext>
main.e2e.spec.<ext>
```

The location for each test type follows the project's convention.

## Common Rationalizations

| Excuse                                                                | Rebuttal                                                                                                                                                         |
| --------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Putting it all in one case lets me write tests faster                 | On failure you cannot tell which behavior broke, and debugging time exceeds the writing time                                                                     |
| A loop works inside a case too                                        | It works, but it stops at the first failure and the remaining cases are not verified. Coverage is lost                                                           |
| Test data is easier to read near where it is used                     | The same data gets duplicated in multiple places, only one side is updated, and they silently diverge                                                            |
| Test IDs can be assigned together later                               | Assigning later means redoing the collision check against existing IDs. Assign them when you write                                                               |
| If case names have IDs, group names are unneeded                      | The unit of numbering is the group. If the group does not name itself, the range for the sequence collision check is undefined                                   |
| Keeping IDs in a table `id` column puts them in one place             | If IDs do not appear in the source, uniqueness cannot be machine-checked. Write statically up to the sequence number, and make only the branch number a variable |
| The last letter of an abbreviation is the layer, so it can be dropped | Guessing from the spelling wrongly splits `CINI` into `CIN` + `I`. The whole spelling is one abbreviation                                                        |

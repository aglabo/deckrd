---
title: "Deckrd Rule: Coding Guidelines (Common)"
description: "Language-independent common coding rules: libraries first, conciseness, functional style first, and fail-first"
version: 1.1.1
---

<!-- textlint-disable
  ja-technical-writing/max-comma,
  ja-technical-writing/sentence-length,
  -->

## Deckrd Rule: Coding Guidelines (Common)

These rules apply to any language. The code examples below are pseudocode. Read them as the equivalent syntax of each
language.

## Basic Policy

- Correctness > speed: prefer correct code over code that merely runs
- Minimal change: change only the requested range, and do not add unneeded refactoring or improvements
- Check, do not guess: read the existing code before you propose or change

## Libraries First Principle

Before writing code, search existing implementations in the following order, and always use what can be used.

1. **Common libraries** (the equivalent of shared / utils / libs in the project)
2. **Module-specific libraries** (existing implementations inside the target module)
3. **External modules** (the language standard library and registered dependencies)

Do not start your own implementation without searching. If existing functions or constants can do the job, use them.

### No Inline Logic

Do not write, as inline logic at the call site, processing that an existing function can express.

```text
Bad — writes it inline although getFilename() exists
  filename = last_segment(split(normalize_path(file_path), "/"))

Good — uses the existing getFilename()
  filename = get_filename(file_path)
```

This principle applies to all processing that can be extracted as a general-purpose utility, such as
string operations, array operations, and path operations.

## Concise Code

- If the same thing can be written with less code, choose that
- If processing of 3 or more lines can be written in 1 line with an existing function, use the existing function
- Do not write redundant intermediate variables, unneeded type casts, or obvious conditional branches
- When the condition is simple, use an early return and keep nesting shallow

## Functional Programming First

- Do not use loops: for array and collection operations, use higher-order functions such as `map` / `filter` / `reduce`
  / `flat_map`
  (or the language's equivalents)
- Express data transformation pipelines as function composition (chaining)
- Move processing with side effects (I/O, state changes) out of loops, and separate it from pure transformation
- When a loop seems necessary, first consider whether a higher-order function can replace it, then write

```text
Bad
  results = []
  for item in items:
    if item.active:
      results.append(transform(item))

Good
  results = items.filter(is_active).map(transform)
```

Likewise, in asynchronous processing, prefer parallel execution over loops that wait one by one.

```text
Bad — waits one at a time
  for file in files:
    await process(file)

Good — when parallel execution is possible
  await all(files.map(process))
```

This section does not apply to languages with no equivalent of higher-order functions (such as plain Bash).
Even then, keep the principles of keeping loop bodies small and separating side effects from transformation.

## Placement of Shared Types and Constants

Do not write types and constants that multiple modules reference directly in implementation files.
Gather types, constants, utility functions, and classes under a shared library, in directories
separated by kind, and import them into implementation files from there.

```text
Bad — the same types and constants are defined in each implementation file
  module-a/exporter        defines the ExportConfig type and DEFAULT_TIMEOUT
  module-b/importer        redefines a type of the same shape and a constant of the same value

Good — placed in only one place, in the shared library
  shared/types             ExportConfig
  shared/constants         DEFAULT_TIMEOUT
  module-a/exporter        imports from shared
  module-b/importer        imports from shared
```

This supports, from the definition side, the search order of the "Libraries First Principle"
(shared library → module-specific → external). A definition that is not in the shared library is not found
by the search, and someone is likely to write it again.

When you move a definition without breaking existing import sources, you may re-export it from the old location to keep
compatibility.

## 内部シンボルの命名

(Naming internal symbols)

**Give a symbol that is not referenced from outside its scope a name that can be told apart from externally public
symbols.**

Follow the language's convention for the distinction (leading underscore, `private` modifier, non-export, and so on).

| Distinguish                                                    | Do not distinguish                               |
| -------------------------------------------------------------- | ------------------------------------------------ |
| Module-internal functions, classes, and constants (not public) | Function parameters                              |
| Variables that play a main role inside a function              | Iteration variables and callback arguments       |
| Variables that hold input or output of external processes      | Variables shared within a setup / teardown scope |
| Variables that represent domain concepts                       | —                                                |

Give function types and interfaces used for dependency injection a suffix equivalent to `Provider`,
so that the name shows it is an injection point.

Apply the same rules to internal helpers in test files
(see [Testing Guidelines](deckrd-rule-testing-guidelines.md)).

## Error Handling

- fail-first principle: do not swallow errors; throw / return error early
- Raise an error for unrecoverable failures (missing file, read failure, invalid input)
- Do not return a fallback value (default value) and continue processing
- Allow an exception only when it can be clearly distinguished from "the normal case the caller expects"
  - Allowed examples: an empty config file (treated as no definitions), omission of an optional setting

## Common Rationalizations

| Excuse                                          | Rebuttal                                                                                                                |
| ----------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| It works, so I will not touch it                | Hard-to-read code makes the cost of fixing it jump when it breaks                                                       |
| This abstraction may be useful in the future    | An unused abstraction is complexity with no value. Add it when it becomes needed                                        |
| I will fix this unrelated code while I am at it | The diff gets messy, and review and rollback become hard. Keep to the scope                                             |
| Only this module uses this type                 | That is only "for now". When a second place appears, only one side gets updated and they silently diverge               |
| Whether it is internal is clear from reading it | A name you cannot judge without reading turns every decision on whether it may be called from outside into code reading |

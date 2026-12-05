---
title: "Deckrd Rule: Coding Guidelines (Common)"
description: "Language-independent common coding rules: library first, simplicity, functional style first, fail-first"
version: 1.1.1
---

## Deckrd Rule: Coding Guidelines (Common)

Applies to any language. Examples are pseudocode.

## Basic policy

- Correctness > speed: correct code over code that merely works.
- Minimal change: only the requested scope. No unneeded refactoring or improvements.
- Check, do not guess: read existing code before you propose or change.
- Do not add an abstraction until needed.

## Library first

Before writing code, search in this order. Always use what is usable.

1. **Common libraries** (project shared / utils / libs or equivalent)
2. **Module-specific libraries** (in the target module)
3. **External modules** (standard library, registered dependencies)

Do not write your own implementation without this search.
Use an existing function or constant that works.

### No inline logic

Do not inline processing an existing function or general utility can express.
Examples are processing of strings, arrays, and paths.

```text
Bad:  filename = last_segment(split(normalize_path(file_path), "/"))
Good: filename = get_filename(file_path)
```

## Concise code

- Prefer the shorter code that does the same thing.
- If an existing function does in 1 line what takes 3 or more, use it.
- No redundant intermediate variables, unneeded casts, or trivial conditionals.
- For simple conditions, early return and shallow nesting.

## Functional programming first

- Do not use loops. Use higher-order functions (`map` / `filter` / `reduce` / `flat_map`, etc.).
- Express data pipelines as function composition (chaining).
- Move side effects (I/O, state changes) outside loops, separate from pure transformation.
- Before writing a necessary loop, consider a higher-order function.

```text
Bad
  results = []
  for item in items:
    if item.active:
      results.append(transform(item))

Good
  results = items.filter(is_active).map(transform)
```

In async code, prefer parallel execution over sequential waiting loops.

```text
Bad
  for file in files:
    await process(file)

Good (when parallel execution is possible)
  await all(files.map(process))
```

Skip this section for languages without higher-order equivalents (such as plain Bash).
Even then, keep loop bodies small and separate side effects from transformation.

## Placement of shared types and constants

- Do not define types or constants that multiple modules reference in implementation files.
- Put types, constants, utility functions, and classes in a shared library.
  Split its directories by kind.
- Implementation files import them from there.
- When moving a definition, you may re-export it from the old location to keep importers working.

```text
Bad:  module-a/exporter and module-b/importer each define ExportConfig and DEFAULT_TIMEOUT
Good: shared/types has ExportConfig, shared/constants has DEFAULT_TIMEOUT, both modules import them
```

## Naming internal symbols

**Name symbols not referenced outside their scope so they differ from public symbols**.
Use the language convention (leading underscore, `private`, non-export, etc.).

| Distinguish                                               | Do not distinguish                         |
| --------------------------------------------------------- | ------------------------------------------ |
| Unpublished module-internal functions, classes, constants | Function parameters                        |
| Variables with a main role in a function                  | Iteration variables, callback arguments    |
| Variables holding external process input or output        | Variables shared in setup / teardown scope |
| Variables representing domain concepts                    | —                                          |

Give dependency-injected function types and interfaces a `Provider`-like suffix.
The suffix marks the injection point.

The same rules apply to internal helpers in test files
(see [Testing Guidelines](deckrd-rule-testing-guidelines.md)).

## Error handling

- Fail-first: do not swallow errors. Throw or return an error early.
- Raise an error for unrecoverable conditions (missing file, read failure, invalid input).
- Do not return a fallback (default) value and continue.
- Continue without an error only for a clearly normal case the caller expects.
  - Allowed: empty config file (treated as no definitions), omitted optional setting

## Common Rationalizations

| Excuse                                            | Rebuttal                                                                                   |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| It works, so I will not touch it                  | Hard-to-read code makes the cost of fixing it soar when it breaks                          |
| This abstraction may be useful someday            | An unused abstraction is complexity without value. Add it when it is needed                |
| I will fix this unrelated code while I am here    | The diff gets dirty and hard to review or revert. Stay in scope                            |
| Only this module uses this type                   | Only for now. When a second place appears, one copy gets updated and they silently diverge |
| You can tell whether it is internal by reading it | A name that requires reading turns every external-call decision into code reading          |

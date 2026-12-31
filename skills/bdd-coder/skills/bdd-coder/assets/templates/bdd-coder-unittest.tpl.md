---
name: BDD Coder test case template
description: >
  Reference template for bdd-coder test implementation.
  Covers append-first principle, test hierarchy with test IDs, and RED-GREEN-REFACTOR patterns.
meta:
  author: atsushifx <https://github.com/atsuishifx>
  license: MIT
---

# BDD Coder Test Implementation Template

## Basic Template

````markdown
# BDD Implementation Task

## Task Summary

[Brief description of feature/functionality to implement]

## Requirements

- [Requirement 1]
- [Requirement 2]
- [Requirement 3]

## Implementation Rules

### Append-First Principle

- First assertion: create a NEW test case (new describe block)
- Second and subsequent assertions: MUST append to the existing test
- Forbidden: a new test block for the same Given/When context
- How: `it.each([...])`, or add expects to the same it block
- Exception: create a new test ONLY if Given/When differs, intent changes, or naming becomes unnatural
- Applies during implementation AND refactoring

### Assertion Granularity

- One assertion per test case (separate it blocks OR it.each rows)
- Group same Given/When assertions via it.each
- Each failure must point to one assertion

### RED-GREEN-REFACTOR Cycle

1. **RED**: Write failing test (test code only, NO implementation)
2. **GREEN**: Write minimal implementation to pass test
3. **REFACTOR**: Improve test and code while keeping tests GREEN

## Coverage Categories

Identify assertions in these categories:

- Normal: Happy path with valid inputs
- Invalid: Type mismatches, null/undefined, wrong formats, out-of-range values
- Edge cases: Boundary values, empty collections, special characters
- False-negative check: Remove or corrupt the implementation and confirm the test turns RED.
- State transition: State-dependent behavior (e.g. initial→active→closed, unauthorized→authorized).
  Valid transitions give correct results. Invalid transitions are rejected.

## Test Structure Example (TypeScript/Vitest)

```typescript
describe('T-PF-OS: getRawOSPlatform', () => {
  describe('Given: runtime parameter provided', () => {
    describe('When: checking normal values', () => {
      describe('Then: [T-01-02] - Detect platform from runtime', () => {
        // Append-first pattern: it.each for grouped assertions
        it.each<[string, string, PlatformType]>([
          ['01', 'windows', 'windows'],
          ['02', 'macos', 'darwin'],
          ['03', 'linux', 'linux'],
        ])('[Normal] T-PF-OS-01-%s: returns the platform for %s', (_branch, input, expected) => {
          const result = getRawOSPlatform(input as AGRuntimeType);
          expect(result).toBe(expected);
        });
      });
    });

    describe('When: checking invalid values', () => {
      describe('Then: [T-01-02] - Detect platform from runtime', () => {
        // Separate Then block for different When context
        it.each<[string, unknown]>([
          ['01', null],
          ['02', undefined],
          ['03', 123],
          ['04', 'invalid'],
        ])('[Error] T-PF-OS-02-%s: returns undefined for %s', (_branch, input) => {
          const result = getRawOSPlatform(input as unknown as AGRuntimeType);
          expect(result).toBeUndefined();
        });
      });
    });
  });
});
```
````

## Implementation Checklist

**Before Starting**:

- [ ] Read the append-first principle in references/roles/implementer.md, "Core Principles"
- [ ] Understand Given/When/Then context matching
- [ ] Review existing test patterns in project

**During Implementation**:

- [ ] First assertion → Create new test block
- [ ] Check Given/When: Same as existing? → Append
- [ ] Check Given/When: Different? → Create new Then block
- [ ] Verify test name reflects behavior clearly
- [ ] Run tests after each assertion (RED → GREEN → REFACTOR)

**After All Assertions**:

- [ ] Review test code: Use it.each effectively
- [ ] Review implementation code: Minimal and clean
- [ ] The task's test files all PASS

## Phase 5: Refactoring Guidance

**Splitting Tests**:

- Split `it.each` into separate `it()` blocks if it improves failure clarity
- Keep splits WITHIN same Then block (same Given/When context)

**Technical Debt**:

- Fragmented Given/When blocks are acceptable during implementation
- Normalize structure during refactoring phases

## Reference

- Role: [references/roles/implementer.md](../../references/roles/implementer.md)
- Core principle: "Append-first principle" in Core Principles section
- Workflow: "Phase 3: RED-GREEN-REFACTOR Loop" section

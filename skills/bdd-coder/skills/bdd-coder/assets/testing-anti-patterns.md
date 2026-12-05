# Testing Anti-Patterns

Patterns that corrupt the BDD cycle. When you recognize one, STOP and restart from Red.

## Anti-Pattern 1: Production Code Before Test

**What it looks like**:
Writing the implementation first, then a test to match it.

**Red flag**:

> "I'll write the implementation, then write tests to cover it."

**Correct behavior**:
Write one failing test. See it fail. Then write the minimum implementation.

## Anti-Pattern 2: Test That Passes Immediately

**What it looks like**:
A new test passes on its first run without any implementation.

**Red flag**:

> Test passes instantly after writing it.

**Correct behavior**:
The test is wrong. Rewrite it so it fails first.
If the behavior is already implemented, check why.

## Anti-Pattern 3: Multiple Tests at Once

**What it looks like**:
Writing 3-5 tests before any implementation.

**Red flag**:

> "Let me write all the tests first, then implement."

**Correct behavior**:
One test. See it fail. Implement. See it pass. Refactor. Repeat.

## Anti-Pattern 4: Green Phase Over-Implementation

**What it looks like**:
While passing one test, also implementing the next 2-3 cases.

**Red flag**:

> "While I'm implementing X, I'll also add Y and Z since they're related."

**Correct behavior**:
Write only the code that makes the current test pass. Nothing more.

## Anti-Pattern 5: "Just This Once" Rationalization

**What it looks like**:
Any reason to skip a BDD phase.
Examples: time pressure, sunk cost, authority, social pressure.

- "We're under deadline, let's skip the test."
- "I already wrote 4 hours of code, I can't delete it now."
- "The senior engineer said TDD is too slow for this."
- "It feels rigid to write a test for something this obvious."

**Correct behavior**:
No exceptions. Acknowledge the pressure. Do the cycle anyway.

## Anti-Pattern 6: Claiming Completion Without Evidence

**What it looks like**:
Claiming "all tests pass" or "implementation is complete" without proof:

- the commands were not run, or
- the full output was not read.

**Red flag**:

> "should work now" / "looks correct" / "I'm confident it passes"

**Correct behavior**:
Run the command. Read the FULL output. Only then make the claim.

## Anti-Pattern 7: Tests Added After Implementation

**What it looks like**:
Tests written after a working implementation, for coverage or a checklist.

**Red flag**:

> "Implementation is done, now let me add tests for it."

**Correct behavior**:
Either:

1. Delete the implementation and start from Red, or
2. Acknowledge this is documentation-testing and treat the coverage accordingly.

## Anti-Pattern 8: False-Positive Test

**What it looks like**:
A test that fails although the implementation is correct.
Usual causes: assertions on internals, or ties to timing, call order, or object identity.

**Red flag**:

> Test fails after a pure refactor that changed no observable behavior.
> Test asserts on internal call order, specific mock invocation count,
> or object identity rather than observable output.

**Correct behavior**:
Assert only on observable behavior.
That is return values, caller-visible state changes, and public side effects.
If a pure refactor breaks a test, rewrite the test.

**Language-specific examples**:

- TypeScript: Asserting an internal helper, not the public return value.
  Example: `expect(spy).toHaveBeenCalledWith(...)`.
  Or `toStrictEqual` on a mutable object reference that changes shape during valid refactors.
- Go: `assert.Equal(t, reflect.TypeOf(x).Name(), "MyStruct")` asserts the type name, not behavior.
- Rust: Comparing `format!("{:?}", result)` instead of the fields (Debug format is not stable).
- Shell: Asserting exact whitespace or column alignment instead of the presence of the expected value.

## Anti-Pattern 9: Skeletal Mock (Coverage-Padding Mock)

**What it looks like**:
Mocking the unit under test itself.
Or mocking so much that the test only verifies the mock's return value.

**Red flag**:

> `vi.mock('./myFunction')` appears in a test for `myFunction` itself.
> Every collaborator including the module under test is mocked.
> The test would still pass if you replaced the implementation with `return undefined`.

**Correct behavior**:
Mock only external dependencies and collaborators **outside** the unit under test.
That is clock, filesystem, network, and non-deterministic system calls.
Real production code MUST exercise the logic of the unit itself.

**Language-specific examples**:

- TypeScript: `vi.mock('./validator')` in `validator.test.ts`.
  Also: `any` in test helpers to bypass type checking.
  It hides mismatches real code would catch.
- Go: An `interface{}` receiver that accepts every type.
  The concrete type's behavior is never verified.
- Rust: `unwrap()` in test setup without documenting why it cannot panic.
- Shell: Stubbing every external command, even the script under test.
  Example: `function my_script() { return 0; }`.

**Distinction from idempotency doubles**:
These are *deterministic test doubles*:

- clock injection (`vi.setSystemTime(fixedDate)`)
- tempdir helpers
- HTTP stubs

They are required for idempotent tests, not forbidden.

See: [../../test-quality.md](../assets/test-quality.md) for the full distinction.

# Test Quality Principles

<!-- cspell:words gocyclo -->

Test quality rules for all languages and frameworks.

---

## Host Environment Safety

Tests must not leave side effects on the host machine.

### Rules

- **Write to tempdir only.** Create test files and directories only inside a temporary directory (MUST).
  Never in `$HOME`, project root, or system paths.
- **Restore after test.** MUST restore every changed file, directory, or environment variable.
  Do it in `afterEach` / `teardown` / destructor, even when the test fails.
- **No real network calls.** Tests MUST NOT connect to external services or APIs.
  Use stubs, recorded responses (VCR/playback), or service containers.
- **No permanent config changes.** Tests MUST NOT write to project config files.
  Nor to user config files (`~/.config`, `~/.local/share`, registry, etc.).

---

## Idempotency

Tests must produce the same result on every run, in any environment, in any order.

### Rules

- **No `Date.now()` / `time.Now()` / `date` in tests.** Inject a fixed timestamp.
  Use a parameter, environment variable, or injected provider.
  Production code that depends on the current time MUST accept a clock parameter.
- **No random values without seeding.** Inject the seed or use a fixed value.
- **No run-order dependencies.** Each test must pass in isolation and in any order.
  Shared mutable state between tests is forbidden.
- **No environment assumptions.** Tests MUST NOT rely on a specific OS locale, timezone, or `$PATH`.
  Nor on tools beyond what the project declares as required.

---

## Mock Discipline

### What to mock (legitimate test doubles)

Mock or stub only **external dependencies and collaborators outside the unit under test**:

- Clock / system time → inject a fixed `Date` / `time.Time` / timestamp
- Filesystem → use a real tempdir (not a mock), or a filesystem stub if I/O is not under test
- Network / HTTP → stub responses or use a recorded fixture
- Non-deterministic system calls → inject a controlled provider

These **deterministic test doubles** are required for idempotency and are NOT forbidden.

### What NOT to mock (AP9 — skeletal mock)

**Never mock the unit under test itself.**

See: [testing-anti-patterns.md](testing-anti-patterns.md) — AP9: Skeletal Mock

### Distinction summary

| Double type                                      | Mock target          | Verdict                  |
| ------------------------------------------------ | -------------------- | ------------------------ |
| Clock injection (`vi.setSystemTime`, `t.Setenv`) | Environment          | Required for idempotency |
| Tempdir (`mktemp -d`, `t.TempDir()`)             | Filesystem isolation | Required for host safety |
| HTTP stub / VCR fixture                          | External network     | Required                 |
| `vi.mock('./myUnit')` on the unit under test     | The unit itself      | **Forbidden (AP9)**      |

---

## CRAP Score

CRAP combines cyclomatic complexity (CC) and branch coverage.
It surfaces high-risk, under-tested code.

> Metric definitions are canonical in [code-metrics.md](code-metrics.md). This section is kept for the quality gate.

### Formula

```bash
CRAP = CC² × (1 - coverage/100)³ + CC
```

Where:

- CC — cyclomatic complexity of the function
- coverage — branch/line coverage percentage for that function (0–100)

### Interpretation

| CRAP score | Risk level | Meaning                       |
| ---------- | ---------- | ----------------------------- |
| ≤ 5        | Low        | Well-tested, simple code      |
| 6–15       | Moderate   | Acceptable; monitor on growth |
| 16–30      | High       | Refactor or increase coverage |
| > 30       | Critical   | Must not ship without fixing  |

### Required actions by score

| Score | Action                                                                    |
| ----- | ------------------------------------------------------------------------- |
| > 30  | BLOCKED — must refactor (reduce CC) or add tests before proceeding        |
| 16–30 | WARN — report to caller with `DONE_WITH_CONCERNS`; include score in notes |
| ≤ 15  | PASS — include score in quality gate report                               |

### How to compute

Use the toolchain's coverage + complexity report:

| Language   | Tool / command                                                                                    |
| ---------- | ------------------------------------------------------------------------------------------------- |
| TypeScript | `vitest run --coverage` → parse per-function `complexity` from coverage JSON, or use `ts-complex` |
| Go         | `go test -cover ./...` + `gocyclo ./...` → compute per function                                   |
| Rust       | `cargo llvm-cov` + `cargo clippy` complexity lint → compute per function                          |
| Shell      | `shellspec --format documentation` + manual CC count (branches in function)                       |

Without an automated per-function score, compute manually.
CC = 1 + (number of `if` / `case` / `while` / `for` / `&&` / `||` branches in the function).

### Fallback when coverage is unavailable

If per-function coverage cannot be obtained, do NOT substitute `coverage = 0`.
Classify by CC alone and record the score as `cov=N/A`:

| CC   | Fallback verdict |
| ---- | ---------------- |
| 1–5  | PASS             |
| 6–10 | WARN             |
| ≥ 11 | CRITICAL         |

Note in the report that coverage tooling was unavailable.
The canonical rule is [code-metrics.md](code-metrics.md).

### Reporting format

Include per-function CRAP scores in the quality gate report:

```bash
CRAP SCORES:
  functionA  CC=3  cov=95%  CRAP=3.0   [PASS]
  functionB  CC=8  cov=60%  CRAP=34.2  [CRITICAL — must fix]
  functionC  CC=5  cov=80%  CRAP=5.4   [PASS]
  functionD  CC=6  cov=N/A  CRAP=N/A   [WARN — coverage unavailable, classified by CC]
OVERALL: 1 critical, 1 warning
```

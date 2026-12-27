---
title: "Code Metrics"
description: "Canonical definitions, formulas, and default thresholds for the five code metrics measured by metrics-analyzer"
version: 1.0.0
---

## Code Metrics

<!-- cspell:words gocyclo gocognit madge Halstead -->

The **canonical source** for what `metrics-analyzer` measures.
Measurement and judgment are separate:

| Layer       | Owner                                                              | Output                                      |
| ----------- | ------------------------------------------------------------------ | ------------------------------------------- |
| Measurement | `metrics-analyzer`                                                 | Per-function values as JSON (`N/A` if none) |
| Judgment    | Caller (Phase 4, `bdd-coder-review`, Phase 6 review input, single) | PASS / WARN / BLOCKED from the thresholds   |

`metrics-analyzer` never judges. The caller compares the values with the thresholds below.

## Metrics

| Metric          | Definition                                                                                   |
| --------------- | -------------------------------------------------------------------------------------------- |
| Cyclomatic (CC) | `CC = 1 + number of decision points`                                                         |
| Cognitive       | Weighted by nesting depth. Linear flow adds nothing. Nesting and control-flow breaks add     |
| Coupling        | Fan-in (Ca), fan-out (Ce), instability `I = Ce / (Ca + Ce)`                                  |
| Halstead        | `n = n1 + n2`, `N = N1 + N2`, `V = N·log2(n)`, `D = (n1/2)·(N2/n2)`, `E = D·V`, `B = V/3000` |
| CRAP            | `CRAP = CC² × (1 - coverage/100)³ + CC`                                                      |

Decision points are these:

- `if`, `elif`, and each `case` arm
- Loops: `while`, `until`, `for`
- `&&`, `||`, and `catch`

Halstead symbols: n1/n2 are distinct operators/operands, N1/N2 are their total occurrences.
If `n2 = 0` or `n = 0`, Halstead is `N/A`, not 0.

## Calculation policy (three steps)

1. Use the language tool if it exists.
2. If not, compute by the formula above and mark `source: "manual"`.
3. If that is also impossible, record `N/A`.

**Never fill `N/A` with 0.** Absent is not zero. A fake 0 coverage produces a false CRITICAL.
`N/A` passes to the judgment layer as "not measured".

## Tools by language

| Metric    | TypeScript                            | Go                      | Rust                          | Shell                                  |
| --------- | ------------------------------------- | ----------------------- | ----------------------------- | -------------------------------------- |
| CC        | `ts-complex`                          | `gocyclo`               | `cargo clippy`                | manual count                           |
| Cognitive | eslint `sonarjs/cognitive-complexity` | `gocognit`              | clippy `cognitive_complexity` | no tool                                |
| Coupling  | `dependency-cruiser` / `madge`        | `go list -deps`         | `cargo tree`                  | no tool                                |
| Halstead  | `ts-complex`                          | no tool                 | no tool                       | no tool                                |
| Coverage  | `vitest run --coverage`               | `go test -coverprofile` | `cargo llvm-cov`              | `shellspec --kcov` via WSL (see below) |

For Shell, metrics without a tool use step 2 (manual) or step 3 (`N/A`).
Per-function Shell coverage needs `kcov`. On Windows run it through WSL.
Without it, coverage is `N/A`.

## Output format (JSON is canonical)

Markdown reports are generated from this JSON.

```json
{
  "task_id": "T-01-02-01",
  "functions": [
    {
      "file": "scripts/a.sh",
      "name": "parse_args",
      "status": "measured",
      "cc": 4,
      "cognitive": "N/A",
      "fan_in": "N/A",
      "fan_out": "N/A",
      "instability": "N/A",
      "halstead": { "n": 18, "N": 42, "V": 175.1, "D": 9.0, "E": 1575.9, "B": 0.06 },
      "coverage": "N/A",
      "crap": "N/A",
      "source": { "cc": "manual", "halstead": "manual" }
    },
    { "file": "scripts/old.sh", "name": "-", "status": "deleted" }
  ]
}
```

- A deleted path gets `status: "deleted"` and no scores.
- `crap` is `N/A` when `cc` or `coverage` is `N/A`. The caller then judges by CC alone (fallback table).

## Default thresholds (used by the judgment layer)

Projects may override these in their settings. Measurement is unaffected.

| Metric | PASS | WARN  | BLOCKED |
| ------ | ---- | ----- | ------- |
| CRAP   | ≤ 15 | 16–30 | > 30    |
| CC     | 1–10 | 11–15 | ≥ 16    |

Fallback when `coverage` is `N/A` (classify by CC alone, as before):

| CC   | Verdict |
| ---- | ------- |
| 1–5  | PASS    |
| 6–10 | WARN    |
| ≥ 11 | BLOCKED |

Cognitive, coupling, and Halstead have no default gate yet. They are reported only.

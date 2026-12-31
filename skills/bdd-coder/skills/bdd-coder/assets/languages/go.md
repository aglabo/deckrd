---
language: go
---

# Go Language Rules

## Build & Run

| Task  | Command          |
| ----- | ---------------- |
| Build | `go build ./...` |
| Run   | `go run .`       |
| Clean | `go clean ./...` |

## Quality Gates

| Gate      | Command                          |
| --------- | -------------------------------- |
| Lint      | `golangci-lint run ./...`        |
| Vet       | `go vet ./...`                   |
| Format    | `gofmt -w .` or `goimports -w .` |
| Test      | `go test -cover ./...`           |
| Test+Race | `go test -race -cover ./...`     |

## Test Framework

| Item         | Value                              |
| ------------ | ---------------------------------- |
| Framework    | `testing` (standard library)       |
| File pattern | `*_test.go`                        |
| Run command  | `go test ./...`                    |
| BDD mapping  | `t.Run("Given ... When ... Then")` |

### Test Structure

```go
func TestFunctionName(t *testing.T) {
    t.Run("T-<scope>-<target>: <target>", func(t *testing.T) {
        t.Run("[Normal] T-<scope>-<target>-01: Given <context> When <action> Then <result>", func(t *testing.T) {
            // Arrange
            // Act
            // Assert
        })
    })
}
```

The test ID check reads every `t.Run(` line, so each one needs an ID.
Write Given, When, and Then in the test case title.

## Complexity and Coverage

<!-- cspell:words gocyclo -->

- Complexity: `gocyclo -avg <files>`
- Coverage: `go test -coverprofile=cover.out ./...`, then parse it with `go tool cover`

## Project Conventions

| Item           | Value                          |
| -------------- | ------------------------------ |
| Extension      | `.go`                          |
| Module system  | Go modules (`go.mod`)          |
| Package naming | Lowercase, no underscores      |
| Error handling | Explicit `error` return values |

## Test Quality (Go-specific)

Canonical host-safety, idempotency, and mock rules:
[../test-quality.md](../test-quality.md)

- Tempdir: Use `t.TempDir()` — auto-cleaned, even on failure.
- Env vars: Use `t.Setenv("VAR", "val")` — auto-restored.
- Clock injection: Accept `time.Time` or `func() time.Time` as a parameter.
  Do not call `time.Now()` directly in the function under test.

## Project Detection

- `go.mod` — module definition (required)
- `go.sum` — dependency checksums
- `*.go` source files

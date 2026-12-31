---
language: rust
---

# Rust Language Rules

## Build & Run

| Task  | Command                 |
| ----- | ----------------------- |
| Build | `cargo build`           |
| Build | `cargo build --release` |
| Run   | `cargo run`             |
| Clean | `cargo clean`           |

## Quality Gates

| Gate       | Command                                               |
| ---------- | ----------------------------------------------------- |
| Lint       | `cargo clippy -- -D warnings`                         |
| Type Check | `cargo check`                                         |
| Format     | `cargo fmt`                                           |
| Test       | `cargo llvm-cov` or `cargo tarpaulin` (with coverage) |
| Test+Doc   | `cargo test --doc`                                    |

## Test Framework

| Item         | Value                                      |
| ------------ | ------------------------------------------ |
| Framework    | Built-in `#[test]` attribute               |
| File pattern | `tests/` directory, `*_test.rs`, or inline |
| Run command  | `cargo test`                               |
| BDD mapping  | Test function names as `given_when_then`   |

### Test Structure

```rust
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn given_context_when_action_then_expected_result() {
        // Arrange
        // Act
        // Assert
        assert_eq!(result, expected);
    }
}
```

### Integration Tests

```rust
// tests/integration_test.rs
#[test]
fn given_context_when_action_then_result() {
    // ...
}
```

## Complexity and Coverage

- Complexity: `cargo clippy` (complexity warnings)
- Coverage: `cargo llvm-cov --json`

## Project Conventions

| Item           | Value                           |
| -------------- | ------------------------------- |
| Extension      | `.rs`                           |
| Module system  | Cargo workspaces and crates     |
| Config files   | `Cargo.toml`, `Cargo.lock`      |
| Error handling | `Result<T, E>` and `?` operator |

## Test Quality (Rust-specific)

Canonical host-safety, idempotency, and mock rules:
[../test-quality.md](../test-quality.md)

- Tempdir: Use `tempfile::tempdir()` (`tempfile` crate). Deleted on drop.
- Clock injection: Accept `SystemTime` or `std::time::Instant` as a parameter.
  Do not call `SystemTime::now()` directly inside the function under test.
- No filesystem side effects: Write test artifacts to `std::env::temp_dir()`.
  Never write to the project directory or `$HOME`.

## Project Detection

- `Cargo.toml` — package manifest (required)
- `Cargo.lock` — dependency lockfile
- `src/main.rs` or `src/lib.rs` — entry point

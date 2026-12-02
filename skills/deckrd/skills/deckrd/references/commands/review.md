---
title: review Command
description: Review documents with phase-specific analysis for design maturation
---

## review Command

<!-- textlint-disable
  ja-technical-writing/sentence-length,
  ja-technical-writing/no-exclamation-question-mark -->
<!-- markdownlint-disable line-length -->

Review documents with phase-specific analysis for design maturation.

The `review` command supports three review phases (explore/harden/fix) that control
the reviewer persona and allowed operations, enabling progressive hardening of
requirements and specifications.

## Usage

```text
/deckrd review                    # Display usage information
/deckrd review usage              # Display usage information

/deckrd review <doc_phase> [--phase <review_phase>]
/deckrd review --phase <review_phase> [@document_path]
```

## Command Modes

### Usage Mode (no args or "usage")

```bash
/deckrd review
/deckrd review usage
```

**Behavior:**

- Display usage information and available options
- Show phase descriptions (explore/harden/fix)
- Show document phase mappings (req/spec/impl/tasks)
- **DO NOT execute any review or modify files**

**Output Example:**

```bash
Review Command - deckrd

Review documents with phase-specific analysis.

Usage:
  /deckrd review                              Show this help
  /deckrd review <doc_phase> [--phase <p>]    Review document by phase
  /deckrd review --phase <p> @<path>          Review specific document

Document Phases:
  req     Review requirements/requirements.md
  spec    Review specifications/specifications.md
  impl    Review implementation/implementation.md
  tasks   Review tasks/tasks.md

Review Phases:
  explore   Design Reviewer - identify gaps, alternatives (default)
  harden    Normative Reviewer - promote to MUST/SHALL, generate DR
  fix       Spec Auditor - normalize, verify consistency

Options:
  --phase <p>       Review phase: explore, harden, fix (default: explore)
  --output <file>   Output file path (default: stdout)
  --lang <lang>     Document language (default: session `lang`, else system)
```

### Review Mode

```text
/deckrd review <doc_phase> [--phase <review_phase>]
/deckrd review --phase <review_phase> [@document_path]
```

**Behavior:**

- Execute document review with specified phase persona
- Generate findings and recommendations
- (harden only) Generate and append DR entries to decision-records.md

## Arguments

| Argument      | Description                          |
| ------------- | ------------------------------------ |
| usage         | Show usage information               |
| `<doc_phase>` | req / spec / impl / tasks            |
| `[@doc_path]` | @path/to/file.md (@ prefix required) |

## Options

| Option   | Required | Default | Description            |
| -------- | -------- | ------- | ---------------------- |
| --phase  | No*      | explore | explore / harden / fix |
| --output | No       | stdout  | Output file path       |
| --lang   | No       | session | Document language      |

- When `doc_phase` is specified, `--phase` is optional (default: explore)
- When `@doc_path` is specified, `--phase` is required

## Argument Resolution

**Resolution order:**

1. No arguments or "usage":
   → Display usage, exit

2. First argument is req/spec/impl/tasks:
   → Interpret as doc_phase, resolve to corresponding file

3. First argument starts with @:
   → Interpret as doc_path, --phase is required

**Document phase to file mapping:**

| Doc Phase | Resolved File                    |
| --------- | -------------------------------- |
| req       | requirements/requirements.md     |
| spec      | specifications/specifications.md |
| impl      | implementation/implementation.md |
| tasks     | tasks/tasks.md                   |

For split specifications or implementation, see [AI Interaction Engine](#ai-interaction-engine).

## Review Phases

### explore Phase

**Persona:** Design Reviewer

**Purpose:** Initial exploration, identify gaps and alternatives

**Rules:**

- SHOULD / MAY language: Allowed
- MUST / SHALL language: **PROHIBITED**
- Decision Records: **PROHIBITED**

**Focus areas:**

- Completeness - are all scenarios covered?
- Ambiguity - are terms clearly defined?
- Alternatives - what other approaches exist?
- Assumptions - are implicit assumptions stated?

### harden Phase

**Persona:** Normative Requirements Reviewer

**Purpose:** Harden requirements, make definitive decisions

**Rules:**

- SHOULD / MAY language: Extract WHEN conditions
- MUST / SHALL language: Promote where evidence supports
- Decision Records: **REQUIRED** for each promotion

**Focus areas:**

- WHEN extraction - identify conditions for SHOULD statements
- Promotion - upgrade SHOULD → MUST with justification
- Gap filling - add missing normative requirements
- DR generation - document each decision

### fix Phase

**Persona:** Spec Auditor

**Purpose:** Final cleanup, ensure consistency

**Rules:**

- SHOULD / MAY language: **PROHIBITED** (no new soft requirements)
- MUST / SHALL language: **PROHIBITED** (no new hard requirements)
- Decision Records: **PROHIBITED**

**Focus areas:**

- Terminology consistency - same terms for same concepts
- Testability verification - each requirement is testable
- Structure normalization - consistent formatting
- Cross-reference validation - all references valid

## DR Integration (harden Phase Only)

When review phase is `harden`, do these steps after the report is generated.
`generate-doc.sh` only writes the report; it does not touch `decision-records.md`.

1. Read each `## DR-XX:` section in the report.
2. Check it against the [DR authoring guideline](../guidelines/decision-record-authoring.md)
   (the `draft` and `両方` items of section 6). Ask the user for information that is missing.
3. Replace `DR-XX` with the next number (the largest existing number + 1, guideline E-2),
   and fill in the timestamp.
   When the DR replaces an existing one, wholly or in part, add its `**Supersedes**:` line (guideline E-1).
4. Append the section to `decision-records.md`, after the last DR section, above `## Deleted Decision Records`
   if present, otherwise above `## Change History`.
   When the new DR is `Accepted` and supersedes another, change only the `**Status**:` line of the old DR,
   as guideline E-1 defines.
5. Raise the version as in [dr command: Version Bump](dr.md#version-bump)
   (adding a DR is MINOR, or MAJOR when an `Accepted` DR supersedes another, with one bump per commit).
6. Format and lint as in [dr command: Format and Lint](dr.md#format-and-lint).

The `explore` and `fix` phases bump nothing: review output is a separate report
document and the reviewed file is never edited in place. A PATCH bump on the
reviewed document is the user's action when they apply findings via
`/deckrd req`, `/deckrd spec`, or `/deckrd impl`.

**DR format in review output:** the same as `decision-records.md`
([decision-record.template.md](../../assets/templates/decision-record.template.md)),
with `DR-XX` in place of the number.

## Preconditions (STRICT)

- Session must exist at `.local/deckrd/session.json`
- `session.active` must be set
- Target document must exist
- For `@path` syntax: `--phase` must be specified

## Error Handling

| Condition                 | Action                          |
| ------------------------- | ------------------------------- |
| No session file           | Error, exit with non-zero       |
| No active module          | Error, exit with non-zero       |
| Target document not found | Error with message, no file ops |
| Invalid doc_phase         | Error with valid options        |
| Invalid review_phase      | Error with valid options        |
| @path without --phase     | Error, require --phase          |

**Error Philosophy:**

- Fail fast
- No partial writes
- No silent fallbacks
- Prefer explicit errors over guessing

## Examples

```bash
# Show usage
/deckrd review
/deckrd review usage

# Review requirements with explore phase (default)
/deckrd review req

# Review requirements with harden phase (generates DR)
/deckrd review req --phase harden

# Review specifications with fix phase
/deckrd review spec --phase fix

# Review specific file with explicit phase
/deckrd review --phase explore @requirements/requirements.md

# Review with output file
/deckrd review req --phase harden --output reviews/req-harden-2026-01-16.md
```

## Prompt & Documents

### Prompt

Each review phase uses its own prompt file:

```text
deckrd/assets/
       └── prompts/review-<phase>.prompt.md
```

### Templates (Phase-Specific)

Each review phase uses a dedicated template:

| Phase   | Template File                        |
| ------- | ------------------------------------ |
| explore | templates/review-explore.template.md |
| harden  | templates/review-harden.template.md  |
| fix     | templates/review-fix.template.md     |

## AI Interaction Engine

Deckrd commands rely on an AI interaction engine to derive documents
from user input and interaction logs.

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

For review mode:

<!-- dprint-ignore -->
```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @review-<phase> @<document> --lang <DOC_LANG> [--output <file>]
```

For split specifications or implementation, pass all files on stdin in one run instead of `@<document>`:

```bash
DOC="$(bash "<DECKRD_SKILL_DIR>/scripts/subcommands/module-docs.sh" <specifications|implementation>)" || exit 1
printf '%s\n' "$DOC" |
  bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @review-<phase> --lang <DOC_LANG> [--output <file>]
```

---
title: req Command
description: Derive a normative requirements document from goals and constraints
---

<!-- markdownlint-disable line-length -->

## req Command

Derive a normative requirements document from the user's goals, ideas, and constraints.

## Usage

```bash
/deckrd req <your requirements or goals by free-form text>
```

## Preconditions

- Session exists with an active module
- `init` is completed for the active module

## Commitment Declaration (REQUIRED)

Before Phase 0, YOU MUST output:

> "I am executing /deckrd req for module [MODULE_NAME].
> I will complete phases in order: 0 -> 1 -> 2 -> 3 -> 4. I will NOT skip phases."

---

## Execution Flow

### Phase 0: Codebase Investigation (delegate to explore-agent)

Delegate to explore-agent before collecting user input:

1. Read `<local_dir>/session.json` to confirm the active module
2. Check for `requirements.md` under the active module path
   - Found: this is a **revision**. Before Phase 3 overwrites it, back up two items.
     Copy its frontmatter `version` and entire `## Change History` table.
     Write them to `<temp_dir>/deckrd-work/requirements-baseline.md`.
     Store as **BASELINE VERSION** and **BASELINE HISTORY**
   - Not found: first generation; leave BASELINE VERSION unset
3. Spawn **explore-agent** with:
   - `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
   - `scope`: `codebase-survey`
   - `directory`: project root
   - `module`: active module (`active` in `<local_dir>/session.json`)
   - `focus`: module name and feature keywords from user input (if available)
   - Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)
4. The agent writes findings to `<temp_dir>/deckrd-work/codebase-context.md`
5. Store the returned **Summary** as **CODEBASE CONTEXT** for Phase 3
6. Proceed to Phase 1 immediately; do NOT wait for the Phase 0 agent

### Phase 1: Initial Input Collection

Ask the user:

- What problem are you trying to solve?
- What are your goals?
- Any constraints or preferences?

Accept free-form text. Store as **USER INPUT**.

### Phase 1-D: Generate System Context Diagram

From USER INPUT, draw an ASCII diagram of the system boundary and external relationships.

```text
[External Actor] --> +------------------+ --> [External System]
                     |   Target System  |
[External Actor] <-- +------------------+ <-- [External System]
```

Rules:

- `+--+` for the boundary box, `|` for vertical sides
- `[Name]` for external actors and systems
- `-->` outgoing data/control flow, `<--` incoming
- ASCII diagrams ONLY. Mermaid, PlantUML, and SVG are PROHIBITED

Present the diagram in Phase 2 for confirmation.
Add "Is the system boundary correct?" as a Hearing Loop question.
Store as **CONTEXT DIAGRAM** for requirements.md Section 2.

---

### Phase 2: Hearing Loop (max 5 rounds)

Fill information gaps by Q&A.
**Fill missing EARS elements first**, then remaining scope gaps.

**Rules**:

- Ask EXACTLY 1 question per round. No exceptions.
- YOU MUST wait for the answer before the next question.
- Multiple simultaneous questions = violation.
- Prefer Yes/No or multiple-choice (A/B/C) over open-ended
- Accumulate answers as **HEARING NOTES**

**Question priority order** (skip if known):

1. EARS/GIVEN: for each FR candidate, ask the condition.
   - Ask: "Under what condition does this apply?"
   - Example: "Is this behavior available to all users, or only authenticated ones?"
2. EARS/type: for each FR candidate without a type, ask which fits.
   - Ask: "Which type fits this candidate?"
   - Options: WHEN (a specific user action), WHILE (a continuous system state).
   - Options: NOT DO (something the system must never do).
3. Scope: in-scope vs out-of-scope
4. Constraints: technical or business
5. Stakeholders: who will use the system

**Termination conditions** (stop when either is met):

1. User responds with "十分" (enough) / "以上です" (that is all) / "OK" / "done" or equivalent
2. All are confirmed:
   1. Purpose (problem to solve)
   2. Scope (in-scope and out-of-scope)
   3. Key functional requirements (at least 3), each with GIVEN and type
   4. Constraints (technical or business)
   5. Stakeholders (who will use it)

### Phase 3: Document Generation

Combined prompt context:

```text
CODEBASE CONTEXT: <Phase 0 findings>
HEARING NOTES:    <Phase 2 accumulated answers>
USER INPUT:       <Phase 1 initial text>
```

Execute:

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @requirements \
  - \
  --lang <DOC_LANG> \
  --output "requirements/requirements.md" <<'DECKRD_CONTEXT'
USER INPUT: <Phase 1 initial text>
CODEBASE CONTEXT: <Phase 0 findings>
HEARING NOTES: <Phase 2 accumulated answers>
DECKRD_CONTEXT
```

Pass the free-text context on stdin with `-` and a quoted heredoc (`<<'DECKRD_CONTEXT'`).
Never put it inside a double-quoted argument: the shell would run any backticks or `$(...)` in it.
Close the heredoc on a line holding only `DECKRD_CONTEXT`; write nothing else on that line.
The output then includes User Stories, Acceptance Criteria, and Open Questions.

### Phase 4: Review Loop (max 3 rounds)

Review the generated `requirements.md` before finalizing.

#### Step 4-1: Self-Review

| Check Item                                 | Pass Criteria                                                    |
| ------------------------------------------ | ---------------------------------------------------------------- |
| Purpose is clearly stated                  | One sentence, unambiguous                                        |
| Scope and Out-of-Scope are explicit        | Both present, no overlap                                         |
| Functional Requirements use EARS syntax    | Each REQ-F has GIVEN + (WHEN/WHILE/NOT DO/WHERE) + THEN          |
| EARS type is labeled per REQ-F             | Each REQ-F declares its EARS type (event/state/unwanted/feature) |
| Non-Functional Requirements are measurable | Quantified where possible (e.g., response < 2 s)                 |
| User Stories cover all stakeholders        | 3–7 stories; each maps to at least one FR                        |
| Acceptance Criteria are testable           | 5 Gherkin scenarios; Given/When/Then are concrete                |
| Open Questions are catalogued              | All unresolved items listed with owner and impact                |
| No contradictions between sections         | FR ↔ NFR ↔ User Stories are consistent                           |

#### Step 4-2: Present Review Findings

**Issues found**: list each with a suggested fix; ask the user to confirm or override:

```toml
[Review Finding]
- REQ-F-002 missing EARS structure (plain SHALL statement) →
  Suggest EARS rewrite:
    GIVEN <condition>
      WHEN <event>
    THEN the system SHALL process X and return Y within Z ms.
  Accept suggestion? (Y/n/custom)

- REQ-F-003 EARS type not labeled →
  Suggest: add "EARS Type: event-driven" above the code block.
  Accept? (Y/n/custom)

- NFR: no measurable target for performance
  Suggested value: < 2 s for 95th percentile. Accept? (Y/n/custom)
```

**No issues**: show a summary and ask for final approval:

```toml
[Review Summary] No critical issues found.
- 5 FRs, 2 NFRs, 4 User Stories, 5 Acceptance Criteria, 2 Open Questions
Approve requirements.md? (Y/revise)
```

#### Step 4-3: Rewrite (if needed)

On a revision request or an accepted suggestion:

1. Collect all revision instructions as **REVIEW NOTES**
2. Re-run Phase 3 with `REVIEW NOTES` appended to the prompt context
3. Return to Step 4-1

**Termination conditions** (stop when either is met):

1. User approves with "Y" / "承認" (approve) / "OK" / "done" or equivalent
2. 3 review rounds completed: present as-is and ask for explicit approval

### Phase 4-5: Version Bump

`generate-doc.sh` overwrites the output.
This resets `version` to the template `1.0.0` and drops the Change History.
Do not bump during the Phase 4 loop. Restore and bump after approval.

On approval:

**First generation** (BASELINE VERSION unset): keep `1.0.0` and the initial row.

**Revision** (BASELINE VERSION set):

1. Write **BASELINE HISTORY** back over the generated Change History table
2. Classify this run's change with the table below
3. Bump from **BASELINE VERSION**, never from the reset `1.0.0`.
   (That corrupts the history and invalidates downstream `based-on: requirements.md v<x.y.z>`.)
4. Write the result to frontmatter `version` and add exactly one Change History row

| Change                               | Bump  |
| ------------------------------------ | ----- |
| Requirement removed, scope redefined | MAJOR |
| Requirement / AC added               | MINOR |
| Clarification, Open Question, typo   | PATCH |

See docs/.deckrd/rules/deckrd-rule-document-versioning.md.

### Phase 5: Second Opinion via Codex

After Phase 4 approval, run:

```bash
/deckrd:deckrd-review req
```

Focus: `risk` (challenge assumptions, surface blind spots, find missing constraints).

**REQUIRED** before `spec` when the requirements:

- Affect external interfaces
- Involve data persistence
- Reference external systems or third-party services

Otherwise **RECOMMENDED**.

**Handling findings:**

- Accept: note which findings to act on before running `spec`
- Reject: always give a rationale; silent rejection is not allowed
- Revisions required: return to Phase 3, regenerate, then re-run Phase 4

Full rule: `docs/.deckrd/rules/deckrd-rule-second-opinion.md`.

---

## Input

Free-form goals, ideas, or problem description.

## Output

Create: `<docs_dir>/<namespace>/<module>/requirements/requirements.md`

## Prompt & Documents

Use this prompt and template for `requirements.md`.

> Note:
> Requirements documents define **normative intent and constraints**.
> Only stated requirements and constraints are normative; examples and explanations are illustrative.

```bash
deckrd/assets/
       ├── prompts/requirements.prompt.md
       └── templates/requirements.template.md
```

## Script

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @requirements - --lang <DOC_LANG> --output "requirements/requirements.md" <<'DECKRD_CONTEXT'
<user_input>
DECKRD_CONTEXT
```

## Session Update

After Phase 5 (or Phase 4 if Phase 5 is skipped), update `<local_dir>/session.json`:

```json
{
  "current_step": "req",
  "completed": ["module", "req"],
  "documents": {
    "requirements": "requirements.md"
  }
}
```

## Next Step

Run `spec`.

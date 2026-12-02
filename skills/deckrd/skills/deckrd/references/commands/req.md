---
title: req Command
description: Derive a normative requirements document from goals and constraints
---

<!-- textlint-disable
  ja-technical-writing/sentence-length
  ja-technical-writing/no-exclamation-question-mark,
  ja-technical-writing/max-comma -->
<!-- markdownlint-disable line-length -->

## req Command

Derive a normative requirements document from the user's goals, ideas, and constraints.

## Usage

```bash
/deckrd req <your requirements or goals by free-form text>
```

## Preconditions

- Session must exist with active module
- `init` must be completed for active module

## Commitment Declaration (REQUIRED)

Before Phase 0, YOU MUST output:

> "I am executing /deckrd req for module [MODULE_NAME].
> I will complete phases in order: 0 -> 1 -> 2 -> 3 -> 4. I will NOT skip phases."

---

## Execution Flow

### Phase 0: Codebase Investigation (delegated to explore-agent)

Before collecting user input, delegate codebase investigation to explore-agent:

<!-- textlint-disable ja-technical-writing/sentence-length -->

1. Read `<local_dir>/session.json` to confirm the active module
2. Check for existing `requirements.md` under the active module path
   - If found: treat this session as a **revision** of existing requirements.
     Before Phase 3 overwrites the file, copy its frontmatter `version` and its
     entire `## Change History` table to
     `<temp_dir>/deckrd-work/requirements-baseline.md`.
     Store them as **BASELINE VERSION** and **BASELINE HISTORY**
   - If not found: this is a first generation — leave BASELINE VERSION unset
3. Spawn **explore-agent** with:
   - `skill_dir`, `local_dir`, `temp_dir`: absolute paths, see "Path arguments" in SKILL.md
   - `scope`: `codebase-survey`
   - `directory`: project root
   - `module`: active module (`active` in `<local_dir>/session.json`)
   - `focus`: module name and feature keywords from user input (if available)
   - Role: [`roles/explorer.md`](../roles/explorer.md) (no subagent: follow it yourself, see SKILL.md)
4. The agent writes findings to `<temp_dir>/deckrd-work/codebase-context.md`
5. Read the **Summary** returned by the agent and store as **CODEBASE CONTEXT** for Phase 3
6. Proceed to Phase 1 immediately — do NOT wait for the agent to complete Phase 0 before starting Phase 1

<!-- textlint-enable ja-technical-writing/sentence-length -->

### Phase 1: Initial Input Collection

Prompt the user:

- What problem are you trying to solve?
- What are your goals?
- Any constraints or preferences?

Accept free-form text. Store as **USER INPUT**.

### Phase 1-D: Generate System Context Diagram

After collecting USER INPUT, generate a system context diagram in ASCII art.
It visualizes the system boundary and external relationships from Phase 1.

```text
[External Actor] --> +------------------+ --> [External System]
                     |   Target System  |
[External Actor] <-- +------------------+ <-- [External System]
```

Rules:

- Use `+--+` for the system boundary box, `|` for vertical sides
- Use `[Name]` for external actors and systems
- Use `-->` for outgoing data/control flow, `<--` for incoming
- ASCII diagrams ONLY — Mermaid, PlantUML, and SVG are PROHIBITED

Present the diagram to the user during Phase 2 for confirmation.
Add "Is the system boundary correct?" as a Hearing Loop question.

Store as **CONTEXT DIAGRAM** for inclusion in requirements.md Section 2.

---

### Phase 2: Hearing Loop (max 5 rounds)

Conduct an interactive Q&A loop to fill information gaps.
**Priority: fill missing EARS elements first**, then fill remaining scope gaps.

**Rules**:

- Ask EXACTLY 1 question per round. No exceptions.
- YOU MUST wait for the user's answer before asking the next question.
- Asking multiple questions simultaneously = violation. Ask 1 question.
- Prefer Yes/No or multiple-choice (A/B/C) questions over open-ended ones
- Accumulate answers as **HEARING NOTES**

**Question priority order** (ask in this order, skip if already known):

1. EARS/GIVEN — For each FR candidate, ask the condition.
   - Ask: "Under what condition does this apply?"
   - Example: "Is this behavior available to all users, or only authenticated ones?"
2. EARS/type — For each FR candidate without a type, ask which type fits.
   - Ask: "Which type fits this candidate?"
   - Options: WHEN (a specific user action), WHILE (a continuous system state).
   - Options: NOT DO (something the system must never do).
3. Scope — In-scope vs out-of-scope boundary
4. Constraints — Technical or business constraints
5. Stakeholders — Who will use the system

**Termination conditions** (stop as soon as either is met):

1. User responds with "十分", "以上です", "OK", "done", or equivalent
2. All items below are confirmed:
   1. Purpose (what problem to solve)
   2. Scope (in-scope and out-of-scope)
   3. Key functional requirements (at least 3) — each with GIVEN and type confirmed
   4. Constraints (technical or business)
   5. Stakeholders (who will use it)

### Phase 3: Document Generation

Build the combined prompt context:

```text
CODEBASE CONTEXT: <Phase 0 findings>
HEARING NOTES:    <Phase 2 accumulated answers>
USER INPUT:       <Phase 1 initial text>
```

Then execute:

<!-- dprint-ignore -->
```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @requirements \
  --lang <DOC_LANG> \
  --output "requirements/requirements.md" <<'DECKRD_CONTEXT'
CODEBASE CONTEXT:
<Phase 0 findings>

HEARING NOTES:
<Phase 2 accumulated answers>

CONTEXT DIAGRAM:
<Phase 1-D diagram>

USER INPUT:
<Phase 1 initial text>
DECKRD_CONTEXT
```

The AI then generates richer output.
The output includes User Stories, Acceptance Criteria, and Open Questions.

### Phase 4: Review Loop (max 3 rounds)

After `requirements.md` is generated, conduct a review loop before finalizing.

#### Step 4-1: Self-Review

Read the generated `requirements.md` and evaluate against the following checklist:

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

Present findings to the user in one of two ways:

**If issues found**: List each issue with a suggested fix, asking the user to confirm or override:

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

**If no issues**: Show a summary and ask for final approval:

```toml
[Review Summary] No critical issues found.
- 5 FRs, 2 NFRs, 4 User Stories, 5 Acceptance Criteria, 2 Open Questions
Approve requirements.md? (Y/revise)
```

#### Step 4-3: Rewrite (if needed)

If the user requests revisions (or accepts any suggestion):

1. Collect all revision instructions as **REVIEW NOTES**
2. Re-execute Phase 3 with `REVIEW NOTES` appended to the prompt context
3. Return to Step 4-1 for the next review round

**Termination conditions** (stop as soon as either is met):

1. User approves with "Y", "承認", "OK", "done", or equivalent
2. 3 review rounds completed — present the document as-is and ask for explicit approval

### Phase 4-5: Version Bump

`generate-doc.sh` overwrites the output file.
Every regeneration in the Phase 4 review loop therefore resets `version`
to the template value `1.0.0`.
It also drops the Change History.
Do not bump during the loop. Restore and bump after approval.

On approval:

**First generation** (BASELINE VERSION unset) — keep `1.0.0` and the initial row.

**Revision** (BASELINE VERSION set) — the file on disk now holds the reset value,
not the released one:

1. Write **BASELINE HISTORY** back over the generated Change History table
2. Classify this run's change with the table below
3. Bump from **BASELINE VERSION** — never from the reset `1.0.0`
4. Write the result to frontmatter `version` and add exactly one Change History row

| Change                               | Bump  |
| ------------------------------------ | ----- |
| Requirement removed, scope redefined | MAJOR |
| Requirement / AC added               | MINOR |
| Clarification, Open Question, typo   | PATCH |

Bumping from the reset `1.0.0` corrupts the Change History.
It also invalidates every downstream `based-on: requirements.md v<x.y.z>` reference.

See docs/.deckrd/rules/deckrd-rule-document-versioning.md.

### Phase 5: Second Opinion via Codex

After Phase 4 approval, invoke `/deckrd:deckrd-review req` for an independent critical review.

This step is **REQUIRED** before transitioning to `spec` when the requirements:

- Affect external interfaces
- Involve data persistence
- Reference external systems or third-party services

In all other cases, this step is **RECOMMENDED**.

**Execution:**

```bash
/deckrd:deckrd-review req
```

Focus: `risk` — challenge assumptions, surface blind spots, identify missing constraints.

**Handling findings:**

- Accept: Note which findings to act on before running `spec`
- Reject: Always provide a rationale — silent rejection is not allowed
- If findings require revisions, return to Phase 3 and regenerate; then re-run Phase 4

See `docs/.deckrd/rules/deckrd-rule-second-opinion.md` for the full rule.

---

## Input

User provides goals, ideas, or problem description in free-form text.

## Output

Create: `docs/.deckrd/<namespace>/<module>/requirements/requirements.md`

## Prompt & Documents

Use the prompt and template to write requirements.md.

> Note:
> Requirements documents define **normative intent and constraints**.
> Only stated requirements and constraints are normative; examples and explanations are illustrative.

```text
deckrd/assets/
       ├── prompts/requirements.prompt.md
       └── templates/requirements.template.md
```

## Script

Execute: [generate-doc.sh](../../scripts/subcommands/generate-doc.sh)

<!-- dprint-ignore -->
```bash
bash "<DECKRD_SKILL_DIR>/scripts/subcommands/generate-doc.sh" @requirements <user_input> --lang <DOC_LANG> --output "requirements/requirements.md"
```

## Session Update

After Phase 5 (or Phase 4 if Phase 5 is skipped), update `<local_dir>/session.json`.
Update these entries only.
Keep every other key in `documents`, such as `*_files` and `universal_dictionary`.
Add `req` to `completed` and keep the steps already there. Never add other steps.
The example shows the standard flow:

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

Run `spec` to derive specifications from requirements.

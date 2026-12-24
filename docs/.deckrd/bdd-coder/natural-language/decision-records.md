---
title: "Decision Records: bdd-coder/natural-language"
module: "bdd-coder/natural-language"
status: Draft
version: 7.1.0
created: "2026-12-17"
---

## DR-01: Record natural-language tasks as task files in a deckrd module

- Status: Proposed
- Context: `tasklist-builder` Role Step 3 writes natural-language lists.
  The target is `<temp_dir>/tasklist/<active>/`.
  This mixes N-xx lists into an existing module.
  Issue #415 proposes `docs/.deckrd/naturallanguage/<module>/` and is marked DR required.
  Issue #211 (closed) fixed `${DECKRD_LOCAL_TEMP}/tasklist/`, which now conflicts.
- Alternatives:
  - Keep `<temp_dir>/tasklist/<active>/` (current).
  - Record in one `tasks/tasks.md` of `docs/.deckrd/naturallanguage/<inferred name>/`.
    Not selected: later requests overwrite or mix with earlier ones.
- Decision: Record each request as one `tasks/task-<xx>-<slug>.tasks.md`.
  The file holds the T-xx tasks of the request.
  The module is `docs/.deckrd/naturallanguage/<inferred name>/`.
  The files are git tracked, same as normal deckrd.
  Basic task lists are covered by DR-06.
- Rationale: The tasks stay tracked, and N-xx lists no longer mix into an existing module.
  Each request keeps its own file.
- Trade-offs: The decision conflicts with #211 for new natural-language requests.
  The affected scripts and `checklist-path.md` need changes (see DR-07 and DR-08).
- Related: REQ-F-001, REQ-F-006

## DR-02: Add tasks to the active module when the inferred name equals it

- Status: Proposed
- Context: When the request concerns the active module, the active module is the natural target.
- Alternatives:
  - Always create a naturallanguage module.
    Not selected: the tasks would be split from the module they concern.
- Decision: When the inferred name differs from the active module, use the naturallanguage module.
  This is the case of DR-01.
  When the names are equal, add the task file and the basic task lists to the active module.
  The file scheme is the same (DR-01, DR-04, DR-06, DR-07).
  Implementation of earlier tasks and task lists works the same way.
  With no active module, use the naturallanguage module.
  If that module already exists, add a new task file to it.
  Create missing index files and `temp/` on demand.
  Existing lists under `<temp_dir>/tasklist/` are out of scope.
- Rationale: One file scheme serves both cases, and the tasks stay with their module.
- Trade-offs: The old path `<temp_dir>/tasklist/` is not used for new requests.
  T-xx numbers continue across task files (DR-09).
- Related: REQ-F-001, REQ-F-002, REQ-F-010, REQ-F-015

## DR-03: A natural-language module contains only tasks/ and temp/

- Status: Partially superseded by DR-17（contents of a natural-language module）
- Context: Natural-language requests need only the tasks document among the spec documents.
- Alternatives: Create the full set (requirements, specifications, implementation, tasks). Not selected.
- Decision: Create only `tasks/` and `temp/`.
  `tasks/` is git tracked.
  `temp/` is git-ignored and holds checklists.
- Rationale: Spec writing and implementation (RGR) are out of scope. Existing bdd-coder is used for implementation.
- Trade-offs: The module is not a complete deckrd module. Later deckrd commands on it may need to handle the missing documents.
- Related: REQ-F-004, REQ-F-011

## DR-04: Git-tracked index files for numbering

- Status: Proposed
- Context: `reserve-n-id.sh` writes `<local_dir>/id-reservations/N-NNN`. It does not depend on the task list location.
- Alternatives:
  - Keep `<local_dir>/id-reservations/N-NNN` (current).
  - Keep a number-holding file under `<ns>/<module>/temp/`.
    Not selected: `temp/` is git-ignored, so numbers are lost on a clone.
- Decision: Keep three index files in `tasks/` of the module.
  `tasks.index` holds the next number of `task-<xx>-<slug>.tasks.md`.
  `tasks.t-id.index` holds the next number of T-xx (DR-09).
  `tasks.n-tasklist.index` holds the next number of `N-<xx>-<slug>.tasklist.md`.
  All index files are git tracked.
  Each file holds one natural number (1, 2, 3), without padding.
  IDs and file names use that number, left-padded with 0 to the existing width.
  The widths are 2 digits for `T-xx` and `task-<xx>`, and 3 digits for `N-xx`.
- Rationale: Numbers are assigned per module and survive a clone or a branch switch.
  A duplicate between branches is found by a check (DR-11).
- Trade-offs: Branches that number in parallel can write the same number.
  Git shows no conflict, so DR-11 adds a check.
  An N-xx number is unique only within a module, while SKILL.md says project-wide.
  Test IDs should use a test scope of their own per module to avoid clashes (decided in spec).
- Related: REQ-F-005, REQ-F-006, REQ-F-009, REQ-C-004 to REQ-C-005

## DR-05: Add a module-builder agent

- Status: Partially superseded by DR-34（run order）
- Context: Natural-language input needs name inference, module creation, and handoff.
  Existing agents:
  - id-manager
  - tasklist-builder
  - checklist-builder
  - explore-agent
  - code-reviewer
  - comment-refiner
  - bdd-coder
- Alternatives:
  - Change only the output path of `tasklist-builder`.
    Not selected: it cannot infer the name or create the module.
  - Create a new skill instead of an agent.
    Not selected: the bdd-coder skill already runs its work through agents.
- Decision: Create a `module-builder` agent beside the existing agents.
  It accepts natural-language input and infers the module name.
  It normalizes the name to lowercase with hyphens.
  If the name is still invalid, it creates nothing and reports an error.
  It creates the module with only `tasks/` and `temp/`.
  It returns the module name.
  The bdd-coder skill runs the agents in order: module-builder, id-manager, tasklist-builder.
  Roles never spawn each other, so the skill also talks to the user.
  It asks for a name when the agent reported an invalid one.
  It asks whether to switch to the module, unless the module equals the active one.
  On consent, it registers the module in `session.json` and makes it active, as `/deckrd module` does.
  It warns first when a bdd-coder run is in progress.
- Rationale: Realizes DR-03 and DR-04 in one place with a single entry point.
- Trade-offs: One more agent to maintain.
- Related: REQ-F-003, REQ-F-004, REQ-F-007

## DR-06: Track basic task lists in tasks/

- Status: Proposed
- Context: Tests and commits refer to N-xx IDs.
  The system decomposes each T-xx task of the task file into basic task lists.
- Alternatives:
  - Keep task lists under `<temp_dir>` (git-ignored).
    Not selected: regeneration can change what an ID means.
- Decision: Record each basic task list as `tasks/N-<xx>-<slug>.tasklist.md`.
  Each list is a child of one T-xx task.
  It records the parent in the frontmatter field `parent`.
  The file is git tracked and numbered by `tasks.n-tasklist.index`.
  bdd-coder receives the N-xx ID, so the index assigns `<xx>`.
  Detailed task lists and checklists stay under `temp/` (DR-07).
- Rationale: The task list is the only record of what an ID means.
  Its progress is kept as well.
- Trade-offs: More tracked files.
  `tasklist.tpl.md`, `find-n-tasklist.sh`, and `checklist-path.md` need changes.
- Related: REQ-F-009, REQ-C-004

## DR-07: Write detailed task lists to the module temp/

- Status: Partially superseded by DR-12（file name and reuse of the detailed task list）
- Context: `tasklist-builder` writes `<slug>-<adjective>.tasklist.md` under `<temp_dir>/tasklist/<active>/`.
  Lists of different modules share that directory, which can conflict.
  The detailed list is temporary and feeds the checklist.
- Alternatives:
  - Keep `<temp_dir>/tasklist/<active>/` (current).
    Not selected: lists of different modules can conflict.
- Decision: Change `tasklist-builder` to write the detailed list to `<ns>/<module>/temp/`.
  The module is the one that holds the specified T-xx task or basic task list.
  The file name becomes `<ID>-<slug>.tasklist.md`.
  `<ID>` is the specified T-xx or N-xx ID.
  The system finds an existing list by the ID, and reuses or updates it.
  The file is git-ignored.
  The scope of a task list is the real module name, not `-` (REQ-F-029).
  `checklist-path.md` and `tasklist.tpl.md` follow this rule.
- Rationale: Each module owns its temporary files, so modules do not conflict.
  The ID in the name replaces the adjective and the hash, and allows reuse and discarding.
- Trade-offs: `tasklist-builder`, `checklist-path.md`, and `find-n-tasklist.sh` need changes.
  Today a list from natural language uses `<slug>-<adjective>`, so that rule is dropped.
  The existing bdd-coder flow is reused with a new location.
- Related: REQ-F-012, REQ-F-029

## DR-08: Resolve IDs in the active module or the module argument

- Status: Proposed
- Context: N-xx numbers are assigned per module (DR-04).
  The same ID can exist in two modules.
- Alternatives:
  - Search all modules.
    Not selected: the ID is ambiguous.
  - Qualify every ID, such as `beta/N-001`.
    Not selected: it makes every command longer.
- Decision: Search only the active module by default.
  Add an optional argument: `/bdd-coder [<module>] <ID>`.
  With the argument, search only that module.
  An unknown module is an error.
  A bare `<module>` is searched in the default namespace and in `naturallanguage`.
  If both hold it, the command stops with an error that lists the candidates.
  `<ns>/<module>` names one module exactly.
  `find-n-tasklist.sh` searches `tasks/` of that module, with the same module argument.
  The argument applies to N-xx and T-xx IDs.
- Rationale: The default keeps current behavior, and the argument covers other modules.
- Trade-offs: The `bdd-coder` skill, `find-n-tasklist.sh`, and `id-manager` need the new argument.
- Related: REQ-F-013, REQ-F-014, REQ-F-028

## DR-09: Support several task files per module with continuing T-xx numbers

- Status: Partially superseded by DR-29（the task document of deckrd）
- Context: An active module holds `tasks.md` (T-xx).
  It can gain task files of natural-language requests.
  The same T-xx would appear in two files.
- Alternatives:
  - Qualify the ID by file, such as `task-03-foo/T-01`.
    Not selected: the user must know the file name.
  - Keep `--force` as a full regeneration that overwrites `tasks.md`.
    Not selected: an ID would change its meaning, and references in tests would break.
- Decision: A module can hold several task files.
  `/deckrd tasks` and the natural-language path continue the T-xx numbers across them.
  An index file under `tasks/` keeps the next number (`tasks.t-id.index`).
  The index is git tracked and has the same format as the other index files.
  A missing index is created from the highest T-xx found in the existing files.
  bdd-coder finds a T-xx in any task file of the target module (DR-08).
  `/deckrd tasks` still stops when `tasks.md` exists and `--force` is not given.
  With `--force` it adds new tasks to `tasks.md`, with new T-xx numbers from the index.
  It marks the earlier tasks as superseded and deletes nothing.
  The marker `status: superseded` is provisional and decided in spec.
  Only a natural-language request creates a new task file.
  `id-manager add-gaps` takes its T-xx numbers from the index.
  It appends to the task file that holds the Target of the gap.
  `/deckrd module` creates the index files and `temp/` as an early setup.
- Rationale: A T-xx stays unique in a module, so `/bdd-coder T-xx` needs no file name.
- Trade-offs: `/deckrd tasks`, `--force`, and `find-n-tasklist.sh` need changes.
  `tasks.md` keeps superseded tasks, so it grows.
  `id-manager resolve` must handle the superseded status.
  This widens the change from bdd-coder to the deckrd plugin.
- Related: REQ-F-016, REQ-F-017, REQ-F-023, REQ-F-027

## DR-10: Implement numbering as a library function with a wrapper script

- Status: Proposed
- Context:
  - Today `reserve-n-id.sh` writes one file per reserved ID.
  - The path is `<local_dir>/id-reservations/N-NNN`.
  - DR-04 and DR-09 keep the next number in index files.
- Alternatives:
  - Keep the script as is, and run it beside the index files.
    Not selected: two sources of numbers can disagree.
  - Add one script per index.
    Not selected: the logic is the same for every index.
  - Put all logic in a script under `scripts/`.
    Not selected: `/deckrd tasks` needs the logic too, and libs are shared by copy.
- Decision: Implement the numbering as the function `get_reserved_id`.
  It lives in `scripts/libs/reserved-id.lib.sh` of the deckrd plugin.
  That directory is the single source of truth, and bdd-coder keeps a copy.
  The function takes the module and the index kind: `task-file`, `task-id`, or `n-id`.
  It returns the number to use in the ID, padded as in REQ-C-005.
  It adds 1 to the value of the index file.
  It creates a missing index file (REQ-F-015).
  It is exclusive: concurrent calls never return the same number.
  It fails with exit code 2 and leaves the file unchanged when the index is not one natural number.
  The method of exclusion is decided in spec.
  The function implements the output and the exit status.
  The exit code is 0 on success, 1 on an invalid argument, and 2 on a broken index file.
  A wrapper script directly under `scripts/` calls the function.
  The wrapper exists in both the deckrd and the bdd-coder plugin.
  The wrapper is `scripts/get-reserved-id.sh` and replaces `reserve-n-id.sh`.
  The wrapper adds no logic of its own.
- Rationale: One function owns all numbering, and the index files are the only source.
  The wrapper keeps a command-line entry point for the agents.
- Trade-offs: The old `id-reservations/` files and their callers need changes.
  The copy in bdd-coder must stay in sync.
  The current `scripts/reserve-n-id.sh` and its callers are replaced.
- Related: REQ-F-018, REQ-F-015, REQ-F-033, REQ-C-005

## DR-11: Detect duplicate numbers by a check and at ID resolution

- Status: Proposed
- Context: Two branches can take the same number from the index files.
  The index changes are identical, and the file names differ by slug.
  Git merges them without a conflict.
- Alternatives:
  - Rely on merge conflicts.
    Not selected: no conflict occurs.
  - Number from the project, not the module.
    Not selected: the index file becomes a shared point.
- Decision: Add a check to the quality gates that reports duplicate numbers in a module.
  The check reads only the IDs in the file names, not the T-xx numbers inside the files.
  At ID resolution, a duplicate ID stops with an error that lists every match.
  The user then tells the AI to renumber the files.
  The old number stays a gap and is never reused.
  The AI takes new numbers from the index files.
  It renumbers the T-xx tasks inside a task file from the next T-xx number.
  It updates the `parent` of the basic task lists that refer to them.
- Rationale: The check finds the problem at merge time, and the error covers a missed check.
- Trade-offs: One more check to maintain.
  A duplicate T-xx without a duplicate file number is found only at ID resolution.
  Renumbering breaks references to the old ID in tests and commits.
  The user should choose files that are not yet referenced.
- Related: REQ-F-024 to REQ-F-026

---

## DR-12: Name detailed task lists `<slug>-<adjective>-<hash>` and make a new one on every run - 2026-12-17 17:30:56

**Phase**: req
**Status**: Accepted
**Supersedes**: DR-07 (file name and reuse of the detailed task list)

### Context

DR-07 names a detailed task list `<ID>-<slug>.tasklist.md` and reuses or updates it by that ID.
The user rejected that reuse in the spec design review.
A half-done implementation must not be carried into a later run.

The work has these levels:

- A T-xx task is a basic requirement.
- It is decomposed into N-xx basic task lists under `tasks/`.
- Each task in an N-xx basic task list is a Scenario.

A detailed task list is a temporary list, made at implementation time under `<ns>/<module>/temp/`.

### Decision

1. Decision 1: The file name of a detailed task list is `<slug>-<adjective>-<hash>.tasklist.md`.
   It holds no T-xx or N-xx ID.
   `/bdd-coder` takes only the ID of a task or basic task list recorded under `tasks/`.
2. Decision 2: Every new run makes a new detailed task list.
   An interrupted or earlier list is not reused or updated, even when the Scenario IDs are the same.
3. Decision 3: Resuming an interrupted session with `--resume` is not a new run.

### Scope

- Applies to: detailed task lists under `<ns>/<module>/temp/` of a deckrd module.
- Unchanged from DR-07:
  - The list is written to the `temp/` of the module that holds the specified task or basic task list.
  - The file is git-ignored.
  - The Scope of each item is the real module name.
- Not decided here:
  - How the adjective and the hash are generated → decided in spec.
  - When earlier lists are deleted → decided in spec.
  - Reuse and rebuild of checklists → decided in spec.

### Alternatives Considered

- Name the list `<ID>-<slug>.tasklist.md`, find it by ID, and reuse or update it (DR-07).
  Rejected: a later run would take over a half-done implementation.
- Leave the ID out of the name, and find the list to reuse by the frontmatter field `task_id`.
  Rejected: it also reuses a half-done implementation.

### Rationale

The main reason is that each run starts without the progress of an earlier one.
The detailed task list is temporary and only feeds the checklist, so it need not outlive its run.
The adjective and the hash keep the file names of different runs apart.

### Consequences

- Positive:
  - A half-done implementation is not carried into a new run.
  - File names of different runs do not collide.
- Negative:
  - Earlier lists stay in `temp/` and accumulate.
  - A file name does not show which task the list belongs to.
  - A new run does not keep the progress recorded in an earlier list.
- Revisit Trigger:
  - Users need a new run to continue from the progress of an earlier list, and `--resume` cannot do it.

### Related

- requirements/requirements.md: REQ-F-012
- requirements/requirements.md: REQ-F-029
- decision-records.md: DR-07
- decision-records.md: DR-06
- GitHub Issue: #415
- GitHub Issue: #417

---

## DR-13: Numbering stops with an error instead of guessing or repairing - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Partially superseded by DR-72（Decision 6）

### Context

The numbering rules do not settle several failure cases:

- which index file content is valid
- which status applies when the store cannot be written
- what happens to exclusive access left by an interrupted call
- which value a new index gets at module creation

They also state uniqueness without the condition under which it holds.

### Decision

1. Decision 1: A valid index value is a number of 1 or more, without padding. One trailing line ending is allowed.
2. Decision 2: Any failure of the numbering store ends with status 2 and issues no number.
3. Decision 3: Leftover exclusive access is never cleared automatically.
4. Decision 4: A missing index file is seeded from existing numbers, including at module creation.
5. Decision 5: Uniqueness is guaranteed only while the index file is kept.
6. Decision 6: A stale index value makes the call fail with status 2 (an error).
   A value is stale when it is not above the highest existing number.
   The call issues no number and sets the index to the highest existing number plus 1.

### Scope

- Applies to: numbering of all kinds in both plugins.
- Not decided here:
  - The length of the bounded wait → decided in implementation.
  - The method of exclusion → decided in implementation.

### Alternatives Considered

- Use the larger of the index and the highest existing number plus 1, and continue.
  Rejected: a stale index would be repaired without the user knowing.
- Normalize padded or spaced values and continue. Rejected: it hides a broken or hand-edited index.
- Add a new exit status for write failures.
  Rejected: callers would have to handle a status that the requirements do not define.
- Clear exclusive access after a time limit.
  Rejected: a slow holder could lose it, and two calls could get the same number.
- Keep a separate record of issued numbers. Rejected: it adds a second source of numbers.

### Rationale

A stopped call can be repaired by the user.
A repeated number changes the meaning of an ID that tests and commits may already cite.

### Consequences

- Positive:
  - No failure case leads to a guessed number.
  - A stale index is reported once, and the next call succeeds.
- Negative:
  - A leftover from an interrupted call blocks numbering until the user removes it.
  - A lost index file can lead to reuse of a number that left no file.
  - REQ-F-018 describes status 2 as a broken index file only.
    Its wording needs to cover the other store failures.
  - A stale index is the one failure that changes the index file.
  - Each call reads the existing numbers.
- Revisit Trigger:
  - Leftover access blocks users often, or a reused number is observed after an index loss.

### Related

- requirements/requirements.md: REQ-F-005
- requirements/requirements.md: REQ-F-015
- requirements/requirements.md: REQ-F-018
- requirements/requirements.md: REQ-F-033
- decision-records.md: DR-04
- decision-records.md: DR-10
- decision-records.md: DR-11

---

## DR-14: Forced task addition is all-or-nothing and ends progress on superseded work - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

Forced task addition supersedes earlier tasks and adds new ones.
The requirements do not say what a partial failure leaves behind.
They also do not say whether bdd-coder can resume a run on a superseded task.

### Decision

1. Decision 1: The task document changes only when all new tasks are recorded.
2. Decision 2:
   A bdd-coder progress record that points to a superseded task is cleared.
   Its task lists and checklists are kept.

### Scope

- Applies to: forced task addition to the deckrd task document.
- Not decided here:
  - How the document is replaced safely → decided in implementation.

### Alternatives Considered

- Keep the tasks written before the failure. Rejected: earlier tasks could be superseded without complete replacements.
- Keep the progress record. Rejected: a resumed run would implement superseded work.
- Clear the progress record on every forced addition. Rejected: it would also end a run on an unaffected task.

### Rationale

Superseded work is not to be implemented, and no file needs to be deleted to ensure that.
Clearing only the record that points to superseded work meets both conditions.

### Consequences

- Positive:
  - A failed addition can be run again from the same document.
- Negative:
  - A run on a superseded task cannot be resumed.
  - Numbers taken by a failed addition remain as gaps.
- Revisit Trigger:
  - Users need to finish a run on a task after it is superseded.

### Related

- requirements/requirements.md: REQ-F-023
- specifications/specifications-numbering.md: R-011
- specifications/specifications-numbering.md: R-012
- decision-records.md: DR-09
- decision-records.md: DR-12

---

## DR-15: Validate every module name before creating anything - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

Name errors lead the system to ask the user for a name. The specification does not define how that answer is checked.
It also does not define the outcome when no answer is possible.

### Decision

1. A user-given name is normalized and checked in the same way as an inferred name. An invalid name is asked for again.
2. A name that yields no test scope of at least 2 characters is invalid.
3. When no name can be obtained, the request ends with an error and nothing is created or written.

### Alternatives Considered

- Option A:
  Accept a user-given name only when it is already valid, without normalizing it.
  Rejected: the same input would be treated differently depending on its source.
- Option B:
  Use a fallback module name when the user cannot be asked.
  Rejected: unrelated requests would collect in one module.

### Rationale

One validation rule for every source keeps invalid module names out.
Stopping before creation leaves no partial module or unused ID.

### Consequences

- Positive:
  - Every created module has a valid name and a derivable test scope.
- Negative:
  - A non-interactive run with an unusable inferred name records nothing.

---

## DR-16: Compare the inferred name with the active module name without its namespace - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

An inferred name has no namespace, while the active module has one.
The target selection depends on which parts are compared.

### Decision

The inferred name is compared with the module name of the active module only.
The namespace is ignored, and the active module name is not normalized.

### Alternatives Considered

- Option A:
  Compare with `<namespace>/<module>`, using the default namespace.
  Rejected: an active module in another namespace could never match.
- Option B: Also normalize the active module name. Rejected: it could make different names match.

### Rationale

The source requirement compares module names.
The user chose the active module, so it is the natural target for a request with the same name.

### Consequences

- Positive:
  - Requests about the active module stay in it, whatever its namespace.
- Negative:
  - The active module takes precedence over a natural-language module of the same name.

---

## DR-17: Resolve a test scope collision of a new module by a numeric suffix - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted
**Supersedes**: DR-03 (contents of a natural-language module)

### Context

A natural-language module gets its name by inference, so two modules can derive the same test scope.
`/deckrd module` stops with an error on such a collision and asks for another scope.
Natural-language modules also have no `module.md` to declare a scope in.

### Decision

1. A colliding test scope receives the smallest unused numeric suffix, starting at 2.
2. The result stays within the existing 2-4 character format.
3. The collision check covers both declared scopes and scopes recorded in the session record.
4. A natural-language module declares its scope in `workspaces/module/module.md`.
   The module therefore holds that file in addition to `tasks/` and `temp/`.

### Alternatives Considered

- Option A:
  Stop with an error, as `/deckrd module` does.
  Rejected: the user did not choose the name, and the natural-language path would be interrupted.
- Option C: Record the scope only in the session record. Rejected: it is lost on a clone.
- Option B: Share the scope between the colliding modules. Rejected: test IDs could clash.

### Rationale

A suffix resolves the collision without another question. Showing the result keeps the user informed.

### Consequences

- Positive:
  - Module creation does not fail on a scope collision.
- Negative:
  - The natural-language path and `/deckrd module` handle a collision differently.
  - REQ-F-004 limits a natural-language module to `tasks/` and `temp/`, so it needs to be widened.

---

## DR-18: Warn before the switch answer and register only the session entry - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

The order of the run-state warning and the user's consent is ambiguous.
The registration process of `/deckrd module` can also add files.
A natural-language module must not have those files.

### Decision

1. The warning is shown before the user answers the switch question.
2. An absent run status counts as not "done".
3. Registration on consent changes only the session record.
4. A module that already has a session entry keeps it. Only the active module changes.

### Alternatives Considered

- Option A:
  Warn after consent, just before switching.
  Rejected: the user would consent without knowing about the unfinished run.
- Option B:
  Skip the warning when no run status exists.
  Rejected: the requirement warns for any status other than "done".
- Option C:
  Run `/deckrd module` with forced initialization.
  Rejected: it adds a file that a natural-language module must not contain.

### Rationale

Consent is meaningful only when the warning comes first.
Changing only the session record adds no file at registration and loses no recorded progress.

### Consequences

- Positive:
  - The user decides with the run state in view.
- Negative:
  - A warning can appear before the first bdd-coder run.

---

## DR-19: Keep implementation progress in tracked records - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Partially superseded by DR-41

### Context

Detailed task lists are temporary and are never reused (DR-12).
Progress must therefore come from a tracked record.
The specification reads that progress but does not say when it is written.
It also does not say where it is kept for every kind of target.

### Decision

1. Decision 1: A completed Scenario is marked finished in its basic task list.
2. Decision 2:
   A run of a basic requirement task covers all its basic task lists.
   A task without a list keeps its progress in its task file.
3. Decision 3: A run of a task or a basic task list does not implement finished Scenarios again.
4. Decision 4: A run that names one Scenario implements it, even when it is finished.

### Scope

- Applies to: new runs and progress records of a deckrd module.
- Not decided here:
  - The notation of the finished mark: decided in implementation.
  - How `--resume` restores a run: covered by DR-20.

### Alternatives Considered

- Take progress from an earlier detailed task list. Rejected: DR-12 forbids its reuse.
- Implement every Scenario again on each run. Rejected: the recorded progress would have no effect.
- Require a basic task list for every task. Rejected: tasks created by `/deckrd tasks` have none.

### Rationale

The basic task list is already the tracked record of an ID (DR-06).
It holds what the ID means and how far it has progressed.

### Consequences

- Positive:
  - Progress survives the deletion of temporary files.
- Negative:
  - Every implementation run changes a tracked file.
- Revisit Trigger:
  - Users need to implement all finished Scenarios of a list again in one run.

### Related

- requirements/requirements.md: REQ-F-012
- specifications/specifications-recording.md: R-009, R-011
- decision-records.md: DR-06, DR-12

---

## DR-20: Resume only from the recorded detailed task list - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

A resumed run is not a new run (DR-12), so it depends on one temporary file.
The specification does not cover the loss of that file.

### Decision

1. Decision 1: A resumed run stops with an error when its recorded detailed task list is missing.
2. Decision 2: The list of an unfinished session is not deleted automatically.

### Scope

- Applies to: `--resume` runs and the retention of detailed task lists.
- Not decided here: the deletion timing of other lists (decided in spec).

### Alternatives Considered

- Create a new list and continue. Rejected: the run would silently become a new run.
- Rebuild the list from the checklist. Rejected: the checklist is made from the list, not the reverse (UD-ART-004).

### Rationale

Stopping keeps the difference between a resumed run and a new run visible to the user.

### Consequences

- Positive:
  - A resumed run never continues on different content.
- Negative:
  - The user has to start a new run after losing the file.
- Revisit Trigger:
  - Temporary files are often removed while a session is unfinished.

### Related

- requirements/requirements.md: REQ-F-012
- specifications/specifications-recording.md: R-008
- decision-records.md: DR-12

---

## DR-21: Report every recording outcome and keep partial records - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

One request writes a task file and one or more basic task lists.
The specification does not say what the user sees when there is no task.
It also does not say what remains when a write fails.

### Decision

1. Decision 1: A request that yields no task ends normally, with a report that nothing was recorded.
2. Decision 2: A failed write stops the path and keeps the records already written.
3. Decision 3: The failure report lists the written files and the unwritten items.

### Scope

- Applies to: the recording of a natural-language request.
- Not decided here: how the user completes or removes a partial record (decided in spec).

### Alternatives Considered

- Delete the written records on failure.
  Rejected: the deletion can also fail, and it removes what the user could inspect.
- Treat no task as an error. Rejected: nothing failed and nothing was written.

### Rationale

Keeping and listing the partial result lets the user see the exact state.
It also adds no second failure path.

### Consequences

- Positive:
  - No record disappears without the user knowing.
- Negative:
  - A task file can remain without some of its basic task lists.
- Revisit Trigger:
  - Partial records cause wrong implementation runs.

### Related

- requirements/requirements.md: REQ-F-006, REQ-F-009
- specifications/specifications-recording.md: R-002, R-004, R-005

---

## DR-22: Stop ID resolution when no module can be selected - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

An ID given without a module argument is searched only in the active module.
No behavior is defined for a session that records no active module.

### Decision

ID resolution stops with an error when there is no module argument and no active module.
The error asks the user for a module argument.

### Scope

- Applies to: resolution of `T-xx`, `N-xx`, and `N-xx-yy` IDs.
- Not decided here: the error message text → decided in implementation.

### Alternatives Considered

- Option A: Search all modules. Rejected: numbers are per module, so the ID can be ambiguous (DR-08).
- Option B: Use the module if only one holds the ID. Rejected: the result would change when another module is added.

### Rationale

The module must be settled before the ID is searched. An explicit argument settles it without guessing.

### Consequences

- Positive:
  - No task of an unintended module is implemented.
- Negative:
  - The user has to type the command again with a module argument.
- Revisit Trigger:
  - IDs become unique across modules.

### Related

- requirements/requirements.md: REQ-F-013
- requirements/requirements.md: REQ-F-014
- decision-records.md: DR-08

---

## DR-23: Repair every duplicate ID by user-directed renumbering without guessing parents - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Partially superseded by DR-29

### Context

The duplicate check reads only file numbers.
A duplicate `T-xx` can therefore appear only at ID resolution.
A basic task list records its parent as a `T-xx`, which is ambiguous while that ID is duplicated.

### Decision

1. Decision 1: A duplicate reported by the check or by ID resolution can be repaired by renumbering.
2. Decision 2: The old `T-xx` can be duplicated.
   The user then decides which basic task lists follow the renumbered task.
3. Decision 3: `tasks.md` is not a renumbering target.

### Scope

- Applies to: task files and basic task lists of one module.
- Not decided here:
  - Repair of a `T-xx` that appears twice inside `tasks.md` → undecided; add a DR when needed.
  - Rewriting references in tests and commits → not done.

### Alternatives Considered

- Option A:
  Repair only duplicates that the check reports.
  Rejected: a duplicate `T-xx` with different file numbers would stay unusable.
- Option B:
  Infer the parent from file history or content.
  Rejected: a wrong inference silently changes the meaning of an ID.
- Option C: Renumber tasks inside `tasks.md`. Rejected: tests and commits are more likely to cite its long-standing IDs.

### Rationale

The main reason is that an ambiguous ID is never resolved by choosing.
DR-11 already has the user direct renumbering after a resolution error.

### Consequences

- Positive:
  - A duplicate between a `task-<xx>` file and another task file has a repair path.
  - No parent reference is moved by guesswork.
- Negative:
  - Renumbering needs an answer from the user when the old `T-xx` is duplicated.
  - A duplicate inside `tasks.md` has no defined repair.
  - REQ-F-026 names only the check as its precondition, so it needs to be widened.
- Revisit Trigger:
  - A duplicate inside `tasks.md` occurs.
  - `parent` comes to identify the task file as well as the task.

### Related

- requirements/requirements.md: REQ-F-025
- requirements/requirements.md: REQ-F-026
- decision-records.md: DR-06
- decision-records.md: DR-11

---

## DR-24: Add no gap task unless its Target is in exactly one task file - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

A gap task is appended to the task file that holds its Target.
A module can hold several task files, so the Target can match none or several.

### Decision

A gap task is added only when exactly one task file holds the Target.
Otherwise the system reports the result, adds no task, and takes no number.

### Scope

- Applies to: gap addition of basic requirement tasks.
- Not decided here: how a Target is matched to a task file → decided in spec.

### Alternatives Considered

- Option A: Append to `tasks.md`. Rejected: the module may not have it, and the task would be separated from its Target.
- Option B: Append to the newest matching file. Rejected: the system would pick one of several matches.
- Option C: Create a new task file. Rejected: only a natural-language request creates one (DR-09).

### Rationale

The destination must follow from the Target. Selecting the file before numbering avoids an unused number.

### Consequences

- Positive:
  - A gap task stays with the work that it completes.
- Negative:
  - The user has to resolve the Target by hand before the gap can be added.
- Revisit Trigger:
  - Targets are often shared by several task files.

### Related

- requirements/requirements.md: REQ-F-027
- decision-records.md: DR-09

---

## DR-25: Run work only under exactly one parent task that is not superseded - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

Forced task addition marks earlier tasks as superseded and keeps them on record.
Their IDs still resolve, and so do the IDs of their basic task lists.

### Decision

1. Decision 1: A superseded task is not run.
2. Decision 2: A basic task list or Scenario under a superseded task is not run.
3. Decision 3: A basic task list or Scenario is run only when its parent identifies exactly one task.

### Scope

- Applies to: ID resolution by `/bdd-coder`.
- Not decided here: restoring a superseded task → undecided; add a DR when needed.

### Alternatives Considered

- Option A: Run it with a warning. Rejected: replaced work could be implemented again.
- Option B: Skip the parent check for `N-xx` IDs. Rejected: superseded work could be run through its basic task list.

### Rationale

A superseded task has been replaced by newer tasks. Its state can be judged only when the parent is unambiguous.

### Consequences

- Positive:
  - Replaced or orphaned work is not implemented.
- Negative:
  - Unfinished Scenarios under a superseded task cannot be run.
- Revisit Trigger:
  - Users need to finish work that was started before a forced task addition.

### Related

- requirements/requirements.md: REQ-F-023
- requirements/requirements.md: REQ-F-025
- decision-records.md: DR-09

---

## DR-26: Read the split specification with shared constraints and file-qualified rule IDs - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

The specification is split into four files by area.
Two points are undefined when it is read as one.
First, the index claims one file per requirement.
Its table covers functional requirements only. Second, every split file numbers its rules from R-001.
A bare rule ID is therefore ambiguous outside its file.

### Decision

- Decision 1:
  Only functional requirements are assigned to exactly one split file.
  Constraints and non-functional requirements apply across the split files wherever they are relevant.
- Decision 2:
  Rule IDs stay local to each split file.
  A reference from outside the file names both the file and the rule ID.

### Scope

- Applies to: the index, the four split files, and documents that cite their rules.
- Not decided here: which rule realizes each constraint in each file.
  The traceability table of that file records it.

### Alternatives Considered

- Assign each constraint and non-functional requirement to one file.
  Rejected because requirements such as cross-platform Bash support are not limited to one area.
- Number rules uniquely across all split files. Rejected because it changes existing rule IDs.
  It also needs coordination between files for every new rule.
- Do nothing. Rejected because a bare rule ID does not identify one rule.

### Rationale

Both decisions remove the ambiguity without changing any behavior or existing rule ID.

### Consequences

- Positive:
  - Every cited rule can be identified.
  - Shared constraints are not read as belonging to the numbering area alone.
- Negative:
  - Cross-file references are longer.
- Revisit Trigger:
  - The split files are merged into one specification.
  - A tool requires rule IDs that are unique across files.

### Related

- requirements/requirements.md: REQ-C-001 to REQ-C-005
- requirements/requirements.md: REQ-NF-002 and REQ-NF-003
- specifications/specifications-index.md: Overview

---

## DR-27: Keep checklists in the module temp/ - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

Checklists are written under `<temp_dir>/checklist/<scope>/`, where the Scope is the module name.
Two modules with the same name in different namespaces would share that directory.

### Decision

A checklist of a deckrd module is written under `<ns>/<module>/temp/`.

### Alternatives Considered

- Add the namespace to the checklist directory under `<temp_dir>`.
  Rejected: the module already has its own temporary directory.
- Keep the current location. Rejected: a run could overwrite the checklist of another module.

### Rationale

Each module owns its temporary files, so names do not collide across modules.

### Consequences

- Positive:
  - Modules with the same name keep separate checklists.
- Negative:
  - The checklist path rule and `--resume` need changes.

### Related

- requirements/requirements.md: REQ-F-029
- decision-records.md: DR-07
- decision-records.md: DR-12

---

## DR-28: Keep the existing N- and T- input forms within one module - 2026-12-17 18:05:05

**Phase**: review-harden
**Status**: Accepted

### Context

bdd-coder accepts `T01-02`, ranges, and `*` today. The specification lists only `T-xx`, `N-xx`, and `N-xx-yy`.

### Decision

1. The existing input forms stay accepted.
2. Each resolved ID follows the module selection, duplicate, and superseded rules.
3. Task lists under `<temp_dir>/tasklist/` are not searched.

### Alternatives Considered

- Accept only `T-xx`, `N-xx`, and `N-xx-yy`. Rejected: current commands would stop working.
- Also search `<temp_dir>/tasklist/`. Rejected: an ID could name two different items.

### Rationale

Users keep their commands, and every ID is resolved by one set of rules.

### Consequences

- Positive:
  - Existing invocation forms keep working.
- Negative:
  - An ID of an old temporary list no longer resolves.

### Related

- requirements/requirements.md: REQ-F-010
- requirements/requirements.md: REQ-F-013
- decision-records.md: DR-08

---

## DR-29: Store every task in task-<xx> files and drop tasks.md - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Partially superseded by DR-39
**Supersedes**: DR-09, DR-23 (in part)

### Context

`tasks.md` has no file number, so a file renumbering cannot repair a duplicate `T-xx` inside it.
A second file form would need its own rule.

### Decision

1. Decision 1: `/deckrd tasks` writes `task-<xx>-<slug>.tasks.md` with `source: deckrd` in the frontmatter.
2. Decision 2: A module holds at most one such file.
   `/deckrd tasks` stops when it exists, unless `--force` is given.
3. Decision 3: `--force` adds tasks to that file and marks its earlier tasks as superseded.
4. Decision 4: `/deckrd update` renames an existing `tasks.md`. Its `T-xx` IDs do not change.
5. Decision 5: A command that finds a remaining `tasks.md` stops and names `/deckrd update`.
6. Decision 6: A duplicate `T-xx` inside one file is repaired by renumbering that file.
   Each of its tasks takes its own new number.

### Alternatives Considered

- Keep `tasks.md` with a special renumbering rule. Rejected: two file forms need two sets of rules.
- Read `tasks.md` as a legacy form. Rejected: the special rule would remain.
- Create a new file on each `--force`. Rejected: the task document of a module would be split.

### Rationale

One file form lets one numbering and repair rule cover every task.

### Consequences

- Positive:
  - Every duplicate `T-xx` can be repaired by the same command.
- Negative:
  - Existing modules need a rename, and the deckrd and bdd-coder plugins need more changes.

### Related

- requirements/requirements.md: REQ-F-016
- requirements/requirements.md: REQ-F-023
- requirements/requirements.md: REQ-F-026
- requirements/requirements.md: REQ-F-036
- decision-records.md: DR-09
- decision-records.md: DR-23

---

## DR-30: Accept only the existing range forms and renumber only reported files - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

The accepted range syntax and the outcome for an unreported file were not defined.

### Decision

1. Decision 1: The accepted forms are `T01-01..03`, `T01-*`, `N-007-01..03`, and `N-007-*`.
2. Decision 2: A renumber instruction that names a file without a reported duplicate changes nothing.

### Alternatives Considered

- Widen the range syntax. Rejected: no request needs it.
- Renumber any named file. Rejected: references to its IDs would break without a reason.

### Rationale

Both rules keep the current behavior and avoid needless changes.

### Consequences

- Positive:
  - The accepted input is fixed and testable.
- Negative:
  - A healthy file cannot be renumbered.

### Related

- requirements/requirements.md: REQ-F-026
- requirements/requirements.md: REQ-F-035

---

## DR-31: End normally when decomposition questions cannot be asked - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

Decomposition can return questions when no user is available to answer them.

### Decision

1. Decision 1: The questions are output, nothing is recorded, and the path ends without an error.

### Alternatives Considered

- End with an error. Rejected: nothing failed, and a run with no task already ends normally.

### Rationale

This treats both results without a record in the same way (DR-21).

### Consequences

- Positive:
  - The questions remain visible.
- Negative:
  - A script cannot tell this result from the exit state alone.

### Related

- requirements/requirements.md: REQ-F-007

---

## DR-32: Judge completion by case results and an unfinished run by session status - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

The specification did not define when a Scenario is complete or when a run is unfinished.

### Decision

1. Decision 1: A Scenario is complete when every Case of it reports `DONE` or `DONE_WITH_CONCERNS`.
2. Decision 2: A run is unfinished while the session status is not `done`.

### Alternatives Considered

- Also require the quality gate to pass. Rejected: it would change how results are written back.
- Treat an old session as finished. Rejected: the run could still be resumed.

### Rationale

Both conditions are the ones that bdd-coder already uses.

### Consequences

- Positive:
  - No new state is needed.
- Negative:
  - A Scenario can be complete while the quality gate fails.

### Related

- requirements/requirements.md: REQ-F-012
- decision-records.md: DR-19
- decision-records.md: DR-20

---

## DR-33: Show the lock file path when exclusive access is not obtained - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

The error for exclusive access must name what holds it (DR-13).

### Decision

1. Decision 1: The error message names the lock file path.

### Alternatives Considered

- Also record the process ID and the time. Rejected: they add content that no rule reads.

### Rationale

The path is what the user needs to remove a leftover lock.

### Consequences

- Positive:
  - The lock file needs no content.
- Negative:
  - The user cannot see which process took the lock.

### Related

- requirements/requirements.md: REQ-F-033
- decision-records.md: DR-13

---

## DR-34: Decompose a request before assigning its IDs - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted
**Supersedes**: DR-05 (run order)

### Context

REQ-F-007 named id-manager and then tasklist-builder.
The existing flow decomposes first, because IDs are assigned to decomposed items.

### Decision

1. Decision 1: tasklist-builder decomposes, id-manager assigns IDs, and the lists are written last.

### Alternatives Considered

- Decompose and write in one call. Rejected: the IDs are not known before decomposition.

### Rationale

The existing agents already work in this order.

### Consequences

- Positive:
  - The natural-language path reuses the existing operations.
- Negative:
  - One request calls tasklist-builder twice.

### Related

- requirements/requirements.md: REQ-F-007
- decision-records.md: DR-05

---

## DR-35: Name detailed task lists from the existing helpers and keep them - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

DR-12 names a detailed task list `<slug>-<adjective>-<hash>`.
The way to make each part and the deletion time were open.

### Decision

1. Decision 1: The slug is a kebab-case summary of at most 4 words and 40 characters.
2. Decision 2: The adjective comes from `adjective_random` of `naming.lib.sh`.
3. Decision 3: The hash is 4 hexadecimal characters of SHA-256, as `naming.lib.sh` makes it.
4. Decision 4: An existing name is never overwritten. A new name is made instead.
5. Decision 5: Detailed task lists are not deleted automatically.

### Alternatives Considered

- Use a 6-character hash. Rejected: regeneration on a collision makes 4 characters enough.
- Delete a list when its run ends. Rejected: the user can no longer inspect it.

### Rationale

Existing helpers give the name, and keeping the lists avoids any loss.

### Consequences

- Positive:
  - No new naming library is needed.
- Negative:
  - Temporary lists accumulate until the user removes them.

### Related

- requirements/requirements.md: REQ-F-012
- decision-records.md: DR-12

---

## DR-36: Keep every progress entry when a module is registered - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

Registration must keep the recorded run state, and its range was not defined.

### Decision

1. Decision 1: Registration keeps every bdd-coder progress entry of the session record.

### Alternatives Considered

- Keep only the run status. Rejected: a resumed run needs the other entries.

### Rationale

Registration only adds a module and makes it active.

### Consequences

- Positive:
  - An interrupted run stays resumable.
- Negative:
  - Old entries stay in the session record.

### Related

- requirements/requirements.md: REQ-F-022
- decision-records.md: DR-18

---

## DR-37: Repair partial records by hand - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

A failed write leaves some records (DR-21), and their cleanup was open.

### Decision

1. Decision 1: The user repairs or removes them by hand, using the reported file list.

### Alternatives Considered

- Complete the records on a second run. Rejected: the run would have to match earlier records.

### Rationale

The report already shows the exact state.

### Consequences

- Positive:
  - No recovery logic is needed.
- Negative:
  - The user has to act on a partial result.

### Related

- requirements/requirements.md: REQ-F-006
- requirements/requirements.md: REQ-F-009
- decision-records.md: DR-21

---

## DR-38: Derive the test scope as the deckrd module command does - 2026-12-17 18:37:04

**Phase**: review-harden
**Status**: Accepted

### Context

A new natural-language module needs a test scope, and its derivation was not stated.

### Decision

1. Decision 1: The scope is derived as `/deckrd module` derives it.
   A name with `-` or `_` gives the initials of its words.
   That scope has at most 4 characters.
   Without them, it is the first 3 characters. Both are uppercase.

### Alternatives Considered

- Let the AI choose the scope. Rejected: the same name could give different scopes.

### Rationale

Both ways of creating a module then give the same scope.

### Consequences

- Positive:
  - The scope is predictable.
- Negative:
  - A one-character name is rejected.

### Related

- requirements/requirements.md: REQ-F-034
- decision-records.md: DR-17

---

## DR-39: Renumber only the later duplicates inside a task file - 2026-12-17 19:04:53

**Phase**: review-explore
**Status**: Accepted
**Supersedes**: DR-29 (Decision 6)

### Context

DR-29 repairs a duplicate `T-xx` inside a file by renumbering the whole file.
That changes IDs that were not duplicated.

### Decision

1. Decision 1: Only the second and later tasks with the same `T-xx` take new numbers.
2. Decision 2: The IDs under a renumbered task follow its new number.
3. Decision 3: The file name does not change.

### Alternatives Considered

- Renumber the file and all its tasks. Rejected: tests and commits lose references that were valid.

### Rationale

A repair changes only what is ambiguous.

### Consequences

- Positive:
  - Valid references stay valid.
- Negative:
  - Renumbering has a second form for this case.

### Related

- requirements/requirements.md: REQ-F-026
- decision-records.md: DR-29

---

## DR-40: Report and end when nothing is left to implement - 2026-12-17 19:04:53

**Phase**: review-explore
**Status**: Accepted

### Context

A run can name work whose Scenarios are all complete. The outcome was not defined.

### Decision

1. Decision 1: The run reports that the work is complete and ends without an error. No list is made.

### Alternatives Considered

- Ask whether to run again. Rejected: naming one Scenario already runs it again.

### Rationale

This treats a run with no work like a request with no task (DR-21).

### Consequences

- Positive:
  - No empty list or checklist is made.
- Negative:
  - Running all Scenarios again takes one command per Scenario.

### Related

- requirements/requirements.md: REQ-F-012
- decision-records.md: DR-19

---

## DR-41: Do not run a request task that has no basic task list - 2026-12-17 19:04:53

**Phase**: review-explore
**Status**: Accepted
**Supersedes**: DR-19 (Decision 2)

### Context

A failed recording can leave a task without a basic task list.
DR-19 lets a task without a list run from its task file.

### Decision

1. Decision 1: A task without a basic task list in a request task file stops with an error.
2. Decision 2: A task in a `source: deckrd` file runs from its task file, as before.

### Alternatives Considered

- Run it from the task file. Rejected: a partial record would be implemented without notice.

### Rationale

A request always records lists, so a missing list shows a partial record.

### Consequences

- Positive:
  - A partial record is not implemented by mistake.
- Negative:
  - The user has to repair the record before running it.

### Related

- requirements/requirements.md: REQ-F-009
- requirements/requirements.md: REQ-F-012
- decision-records.md: DR-19
- decision-records.md: DR-37

---

## DR-42: Assign numbers only after the generated tasks pass every check - 2026-12-17 19:55:09

**Phase**: review-harden
**Status**: Accepted

### Context

A content check can fail after the deckrd task file is written.
The same command cannot then generate again, because it stops when that file exists.

### Decision

1. Decision 1: Take numbers and write the deckrd task file only after the output passes every check.
2. Decision 2: On failure, leave the deckrd task file unchanged and take no number.

### Alternatives Considered

- Check after writing and delete the file on failure.
  Rejected: taken numbers become gaps, and an appended file cannot be restored.
- Run again with `--force`. Rejected: the failed tasks stay as superseded tasks.

### Rationale

The user can run the same command again after a failure.

### Consequences

- Positive:
  - A failed output affects no number and no record.
- Negative:
  - Checking and recording become separate steps.

### Related

- requirements/requirements.md: REQ-F-016
- requirements/requirements.md: REQ-F-023
- specifications/specifications-numbering.md: R-009, R-010, R-016

---

## DR-43: Judge a superseded progress record from the task list content - 2026-12-17 19:55:09

**Phase**: review-harden
**Status**: Accepted

### Context

The name of a detailed task list holds no ID.
A resumed run also skips ID resolution.
The record path alone therefore cannot stop superseded work.

### Decision

1. Decision 1: Judge a record by the parent task of the task list items it points to.
2. Decision 2: When that cannot be judged, keep the record and warn the user.
3. Decision 3: A resumed run checks the parent task first and stops when it is superseded.

### Alternatives Considered

- Judge by the file name. Rejected: the name holds no ID.
- Clear the record on every forced addition. Rejected: unrelated work could not be resumed.
- Clear a record that cannot be judged. Rejected: unaffected work could be lost.

### Rationale

The check at resume also covers a record that was kept without a judgment.

### Consequences

- Positive:
  - Superseded work is not resumed.
- Negative:
  - The deckrd plugin depends on the content of task lists.

### Related

- requirements/requirements.md: REQ-F-023
- specifications/specifications-numbering.md: R-017
- specifications/specifications-recording.md: R-008, R-019
- decision-records.md: DR-14

---

## DR-44: Identify task file kinds and task states from the file content - 2026-12-17 19:55:09

**Phase**: review-harden
**Status**: Accepted

### Context

One module can hold a deckrd task file and request task files.
Two plugins read and write them.
The identifying values and the unit of the superseded marker are not defined.

### Decision

1. Decision 1: A deckrd task file has `source: deckrd`.
   A request task file has `source: natural-language`.
2. Decision 2: Renaming `tasks.md` sets `source: deckrd`.
   When a deckrd task file already exists, stop and change nothing.
3. Decision 3: The slug of a request task file summarizes the request.
   It has at most 4 words and 40 characters.
4. Decision 4: The superseded marker belongs to each task, not to the file.

### Alternatives Considered

- Identify the kind by the file name. Rejected: both kinds use the same form.
- Merge the two files on rename. Rejected: duplicate `T-xx` numbers would need guessing.
- Use the module name as the slug. Rejected: request files could not be told apart by name.
- Mark the whole file as superseded. Rejected: appended tasks would be covered too.

### Rationale

Both plugins can judge by the same content.

### Consequences

- Positive:
  - A forced addition has one destination.
- Negative:
  - A module with both files has to be fixed by hand.

### Related

- requirements/requirements.md: REQ-F-006
- requirements/requirements.md: REQ-F-036
- specifications/specifications-numbering.md: R-011, R-018, R-019
- specifications/specifications-recording.md: R-019, R-023
- decision-records.md: DR-29

---

## DR-45: Bring the changes of both plugins into main at once - 2026-12-17 19:55:09

**Phase**: review-harden
**Status**: Accepted

### Context

The task file form spans both plugins, and no compatibility code is written.
When only one change is published, the other plugin cannot read the tasks.

### Decision

1. Decision 1: Collect both changes on an integration branch and merge them into main at once.
2. Decision 2: The integration branch is the `feat-415` branch in this repository.
3. Decision 3: The `feat-416` and `feat-417` branches open pull requests to it.
   Create the `feat-417` branch after `feat-416` is merged.
4. Decision 4: The CI pull request triggers also cover the integration branch.
5. Decision 5: The pull request from `feat-415` to main closes the Issues.

### Alternatives Considered

- Merge each change into main. Rejected: the published plugins would disagree for a while.
- Add compatibility code. Rejected: two file forms would need rules.
- Use a separate repository for each Issue.
  Rejected: the shared copy test compares both plugins in one repository.
- Run the checks by hand for pull requests to the integration branch.
  Rejected: a missed run would not be noticed.

### Rationale

An integration branch avoids a mismatch without compatibility code.

### Consequences

- Positive:
  - The main branch always holds a matching pair.
- Negative:
  - The integration branch lives longer.

### Related

- requirements/requirements.md: REQ-F-036
- decision-records.md: DR-29

---

## DR-46: Change files with scripts that can be tested - 2026-12-17 19:55:09

**Phase**: review-harden
**Status**: Accepted

### Context

The feature renames, creates, rewrites, and clears files and records.
Examples are the rename of `tasks.md`, forced task addition, renumbering, and gap addition.
Agent instructions alone give results that cannot be reproduced or tested automatically.

### Decision

1. Decision 1: Every change to a file or record of this feature is made by a function or script.
2. Decision 2: The same input gives the same result, and automated tests verify it.
3. Decision 3: The agent writes the task content, and the skill asks the user and selects the targets.
   Neither edits the files directly.
4. Decision 4: Values that vary, such as random names and times, can be fixed in tests.

### Alternatives Considered

- Limit scripts to ID rewrites. Rejected: a rename or a deletion can also lose records.
- Use agent instructions only. Rejected: a missed change would not be detected.
- Put the dialogue into scripts too. Rejected: the skill owns the dialogue with the user.

### Rationale

A file change follows fixed rules, so tests can fix its result.

### Consequences

- Positive:
  - A failed or missed change is found by tests.
- Negative:
  - More scripts and tests are needed.

### Related

- requirements/requirements.md: REQ-F-023
- requirements/requirements.md: REQ-F-026
- requirements/requirements.md: REQ-F-036
- requirements/requirements.md: REQ-NF-002
- specifications/specifications-numbering.md: R-011, R-017 to R-019, R-021, R-022
- specifications/specifications-recording.md: R-004, R-005, R-013, R-018
- specifications/specifications-resolution.md: R-016 to R-020, R-024, R-030, R-031

---

## DR-47: Use one task file form in every command that writes tasks - 2026-12-17 20:18:15

**Phase**: review-harden
**Status**: Accepted

### Context

`/deckrd tasks` is not the only command that writes tasks.
`/deckrd rev --to tasks` writes `tasks.md`, and a left `tasks.md` stops the other commands.

### Decision

1. Decision 1: Every command that writes tasks uses `task-<xx>-<slug>.tasks.md` with `source: deckrd`.
2. Decision 2: The deckrd task file is found by its `source` value, not by a fixed file name.

### Alternatives Considered

- Let `rev` write `tasks.md` and rename it later. Rejected: other commands would stop at once.
- Drop `rev --to tasks`. Rejected: tasks could not be recovered from code.

### Rationale

One form needs one rule for numbering and repair (DR-29).

### Consequences

- Positive:
  - A module holds one deckrd task file on every path.
- Negative:
  - `rev` also has to take numbers and record them.

### Related

- requirements/requirements.md: REQ-F-036
- specifications/specifications-numbering.md: R-018
- decision-records.md: DR-29, DR-44

---

## DR-48: Rename all modules at once with `update --update` - 2026-12-17 20:18:15

**Phase**: review-harden
**Status**: Accepted

### Context

`/deckrd update` changes nothing without `--update`.
A left `tasks.md` stops other commands and asks the user to run the update.

### Decision

1. Decision 1: Rename only with `--update`. Without it, list what would be renamed.
2. Decision 2: The rename covers every module.
3. Decision 3: When any module has a conflict, rename none and take no number.

### Alternatives Considered

- Rename without `--update`. Rejected: it breaks the list-only contract.
- Rename only the active module. Rejected: each module switch would stop again.
- Rename the modules without conflicts. Rejected: the migration would stay half done.

### Rationale

The user can check every target before a change.

### Consequences

- Positive:
  - The migration finishes in one run.
- Negative:
  - One conflict blocks the migration of all modules.

### Related

- requirements/requirements.md: REQ-F-036
- specifications/specifications-numbering.md: R-019, R-020, R-022
- decision-records.md: DR-44

---

## DR-49: Check the write-back target before a resumed run implements - 2026-12-17 20:18:15

**Phase**: review-harden
**Status**: Accepted

### Context

A resumed run skips ID resolution, so the `tasks.md` check there does not run.
After the rename, an earlier list can name a task file that does not exist.

### Decision

1. Decision 1: A resumed run checks the task file state before implementing.
2. Decision 2: When `tasks.md` remains or the target file is missing, stop and change nothing.

### Alternatives Considered

- Map the old name to the new file. Rejected: it is compatibility code.
- Implement without writing back. Rejected: the progress would not be recorded.

### Rationale

Stopping first keeps the records and the code consistent.

### Consequences

- Positive:
  - No run loses its progress.
- Negative:
  - An unfinished run cannot be resumed across the rename.
    The user starts a new run with the ID.

### Related

- requirements/requirements.md: REQ-F-036
- specifications/specifications-recording.md: R-008, R-016, R-025
- decision-records.md: DR-32, DR-43

---

## DR-50: Put the superseded marker directly under the task heading - 2026-12-17 20:18:15

**Phase**: review-harden
**Status**: Accepted

### Context

The deckrd plugin writes the marker and the bdd-coder plugin reads it.
The marker belongs to a task, but its position is not defined.

### Decision

1. Decision 1: The marker is on the line directly under the heading of its task.
2. Decision 2: Both plugins follow one definition in the numbering specification.

### Alternatives Considered

- List superseded numbers in the frontmatter. Rejected: the state is away from the task.
- Leave it to each plugin. Rejected: unit tests would not find a mismatch.

### Rationale

A reader judges the state where it finds the task.

### Consequences

- Positive:
  - Both plugins judge a superseded task the same way.
- Negative:
  - The numbering specification has to be revised.

### Related

- requirements/requirements.md: REQ-F-023
- specifications/specifications-numbering.md: R-011
- specifications/specifications-resolution.md: R-011
- decision-records.md: DR-44

---

## DR-51: Create index files without issuing a number - 2026-12-17 20:18:15

**Phase**: review-harden
**Status**: Accepted

### Context

Module creation prepares the index files, and no task uses a number at that time.
Creating them by issuing a number would leave a gap.

### Decision

1. Decision 1: The numbering library creates a missing index without issuing a number.
2. Decision 2: It uses the same initial value and exclusive access as issuing a number.

### Alternatives Considered

- Take one number to create the index. Rejected: every new module would have a gap.
- Let module setup write the index. Rejected: the rules would be in two places.

### Rationale

The numbers keep one source (DR-10).

### Consequences

- Positive:
  - The numbers of a new module start at 1.
- Negative:
  - The shared library has one more operation.

### Related

- requirements/requirements.md: REQ-F-015
- specifications/specifications-numbering.md: R-003, R-005, R-013
- decision-records.md: DR-10

---

## DR-52: Make no detailed task list in `/deckrd tasks` - 2026-12-17 20:51:29

**Phase**: review-harden
**Status**: Accepted

### Context

`/deckrd tasks` makes detailed task lists in advance.
Every bdd-coder run makes a new list and never reuses one.

### Decision

1. Decision 1: `/deckrd tasks` makes no detailed task list.

### Alternatives Considered

- Keep making them from the new task file. Rejected: no run would use them.

### Rationale

A list that no run reads only adds files.

### Consequences

- Positive:
  - No unused list is left.
- Negative:
  - A user cannot read a detailed list before a run.

### Related

- requirements/requirements.md: REQ-F-038
- specifications/specifications-numbering.md: R-024
- decision-records.md: DR-12

---

## DR-53: Build the deckrd task file slug from the module name - 2026-12-17 20:51:29

**Phase**: review-harden
**Status**: Accepted

### Context

A request task file takes its slug from the request.
The deckrd task file has no request to summarize.

### Decision

1. Decision 1: The slug of the deckrd task file is built from the module name.

### Alternatives Considered

- Summarize the specification. Rejected: the same input could give another name.

### Rationale

A module holds one such file, so the module name identifies it.

### Consequences

- Positive:
  - The file name can be predicted.
- Negative:
  - The name says nothing about the tasks.

### Related

- requirements/requirements.md: REQ-F-036
- specifications/specifications-numbering.md: R-018
- decision-records.md: DR-44

---

## DR-54: Warn and keep an unfinished record on rename - 2026-12-17 20:51:29

**Phase**: review-harden
**Status**: Accepted

### Context

An unfinished bdd-coder record can point to a list that names `tasks.md`.
Lists under `<temp_dir>/tasklist/` must not be changed.

### Decision

1. Decision 1: The rename warns the user and keeps the record and the list unchanged.
2. Decision 2: The warning holds the list path and the new file name.

### Alternatives Considered

- Rewrite the list. Rejected: existing lists must not be changed.
- Clear the record. Rejected: the user would lose track of the run.

### Rationale

The user learns which run to finish or start again.

### Consequences

- Positive:
  - No existing list is changed.
- Negative:
  - That run cannot be resumed after the rename (DR-49).

### Related

- requirements/requirements.md: REQ-F-039
- specifications/specifications-numbering.md: R-025
- decision-records.md: DR-49

---

## DR-55: Stop `rev --to tasks --force` on an existing task file - 2026-12-17 21:17:17

**Phase**: review-fix
**Status**: Accepted

### Context

`/deckrd tasks --force` adds tasks to the deckrd task file.
The behavior of `rev --to tasks --force` was not decided.

### Decision

1. Decision 1: `/deckrd rev --to tasks --force` stops with an error when the deckrd task file exists.

### Alternatives Considered

- Append as `/deckrd tasks --force` does. Rejected: `rev` creates missing documents only.

### Rationale

An existing document is neither replaced nor extended by `rev`.

### Consequences

- Positive:
  - No task is superseded by reverse engineering.
- Negative:
  - The user adds tasks with `/deckrd tasks --force`.

### Related

- specifications/specifications-numbering.md: R-026
- decision-records.md: DR-47

---

## DR-56: Bound the lock wait at 3 minutes - 2026-12-17 21:17:17

**Phase**: review-fix
**Status**: Accepted

### Context

A numbering call waits for the lock, and the wait had no upper limit.

### Decision

1. Decision 1: The wait is at most 3 minutes. The value is adjusted from test results.

### Alternatives Considered

- Leave the value to the implementation. Rejected: no test could judge it.

### Rationale

A call never waits forever.

### Consequences

- Positive:
  - The wait has a value that tests can check.
- Negative:
  - A leftover lock delays the error by up to 3 minutes.

### Related

- specifications/specifications-numbering.md: R-004
- decision-records.md: DR-33

---

## DR-57: Use one form for every slug - 2026-12-17 21:34:51

**Phase**: review-fix
**Status**: Accepted

### Context

File names of task files, basic task lists, and detailed task lists hold a slug.
Only some of them had a form and a length limit.

### Decision

1. Decision 1: Every slug is kebab-case. Where kebab-case is not permitted, it is snake_case.
2. Decision 2: Every slug has at most 4 words and at most 40 characters.
3. Decision 3: A longer source is cut after the last whole word that fits both limits.

### Alternatives Considered

- Keep a form per file kind. Rejected: one test could not check every name.

### Rationale

One form gives one rule to implement and to test.

### Consequences

- Positive:
  - Every file name can be checked with one pattern.
- Negative:
  - A long module name is shortened in the deckrd task file name.

### Related

- requirements/requirements.md: REQ-C-006
- specifications/specifications-recording.md: R-019, R-024
- decision-records.md: DR-12, DR-53

---

## DR-58: Split the deckrd tasks into several task files - 2026-12-17 22:18:51

**Phase**: tasks
**Status**: Accepted

### Context

One generation of all tasks of this module ran over the AI time limit.
DR-44 allowed one deckrd task file in a module.

### Decision

1. Decision 1: A module holds one or more deckrd task files, split by module or function unit.
2. Decision 2: A file holds about 100 cases at most, and a test target is never split across files.
3. Decision 3: Each file is generated on its own. Numbers are taken after every file passes its checks.
4. Decision 4: The slug of a file is built from the name of its module or function unit.
5. Decision 5: `--force` writes new task files and marks the earlier deckrd tasks superseded.

### Alternatives Considered

- Generate in parts and merge into one file. Rejected: the file grows too large to read.
- Append to an existing file on `--force`. Rejected: the target file would have to be chosen.

### Rationale

Several task files per module are already the base form for requests.

### Consequences

- Positive:
  - A generation stays within the time limit, and a failed file can be generated again alone.
- Negative:
  - The finalizing script has to number and write several files.

### Related

- requirements/requirements.md: REQ-F-023, REQ-F-036
- specifications/specifications-numbering.md: R-011, R-018, R-021
- decision-records.md: DR-44, DR-47, DR-53

---

## DR-59: Create the task files on `--force` when none exists - 2026-12-17 22:23:26

**Phase**: tasks
**Status**: Accepted

### Context

`--force` adds tasks to a module that has a deckrd task file.
The behavior without such a file was not decided.

### Decision

1. Decision 1: `/deckrd tasks --force` without a deckrd task file creates the files as without `--force`.

### Alternatives Considered

- Stop with an error. Rejected: nothing is lost by creating the files.

### Rationale

The result the user asks for is the same, and no existing record is touched.

### Consequences

- Positive:
  - The command succeeds in both states.
- Negative:
  - The user is not told that there was nothing to supersede.

### Related

- specifications/specifications-numbering.md: R-027
- decision-records.md: DR-58

---

## DR-60: Name the scripts and share the module functions in a library - 2026-12-17 23:04:58

**Phase**: tasks
**Status**: Accepted

### Context

Several scripts of the plans had no file name, so tasks could not name a test target.
Both plugins need the module functions.

### Decision

1. Decision 1: `module-setup.lib.sh` is named `libs/module.lib.sh` and holds the shared module functions.
2. Decision 2: `module_normalize` in that library replaces invalid characters. `validate_and_normalize` stays unchanged.
3. Decision 3: deckrd uses `finalize-tasks.sh`, which also does the `--force` addition.
4. Decision 4: deckrd uses `libs/tasks-md.lib.sh` and `rename_tasks_md` for `tasks.md`.
5. Decision 5: deckrd uses `clear_superseded_record` and `make_slug`.
6. Decision 6: bdd-coder writes records with `setup-module.sh` and `write-tasks.sh`.
7. Decision 7: bdd-coder makes lists with `create-tasklist.sh` and `create-checklist.sh`.
8. Decision 8: bdd-coder uses `mark-done.sh` and `check-resume.sh`.
9. Decision 9: bdd-coder repairs records with `renumber-ids.sh` and `append-gap-task.sh`.
10. Decision 10: deckrd creates the index files with `create_index_files` of the numbering library.

### Alternatives Considered

- A separate `module-normalize.sh` script. Rejected: a library function serves both plugins.
- A separate script for the `--force` addition. Rejected: the all-or-nothing write would exist twice.

### Rationale

A name per script lets every test name its target, and one library keeps the module behavior equal.

### Consequences

- Positive:
  - Tasks and plans name the same files.
- Negative:
  - Arguments, outputs, and exit statuses of several scripts are still open.

### Related

- specifications/specifications-module.md: R-001, R-002
- decision-records.md: DR-10, DR-15, DR-46

---

## DR-61: Fix the contracts of module setup, request records, and slugs

**Phase**: review-harden
**Status**: Accepted

### Context

Tests cannot be written without statuses, outputs, and formats for setup and recording.
One ignore rule also excludes a valid record whose slug holds `api-key`.

### Decision

1. Decision 1: `setup-module.sh` exits 0 on success, 1 on a name error, and 2 on other failures.
   On success it prints `MODULE: naturallanguage/<name>` and `TEST_SCOPE: <SCOPE>`.
2. Decision 2: The caller passes the name after `--`, as in `setup-module.sh --activate -- "<name>"`.
3. Decision 3: `make_slug <text>` returns kebab-case. `make_slug <text> _` returns snake_case.
   No file name of this feature uses snake_case.
4. Decision 4: A request takes its `task-<xx>` number first.
   It then takes every `T-xx` and then every `N-xx`.
5. Decision 5: A basic task list has `title`, `module`, and `parent` in its frontmatter.
   Each item is a check box line with its ID and title, followed by these fields:
   - `Scope`: the module
   - `Handoff`: the instruction, as a quoted block
   - `Depends-on`: `N-xx-yy` IDs, or `-`
6. Decision 6: `make_slug` exits 1 when no slug character remains. No file is written.
   A first word over 40 characters is cut at 40.
7. Decision 7: The ignore rules get no exception for record files.
   When the ignore rules match a record file name, the call fails with status 1 and writes nothing.
   The caller then gives another name, so the slug changes.
   The frontmatter `summary` keeps the meaning that the name lost.
8. Decision 8: `write-tasks.sh` checks all content before its first write.
   - Every task, list, and item has an ID.
   - No ID repeats in the content or in the module records.
   - Every `parent` is a task of the content.
   - No target file exists.

   A failed check or empty content exits 1.
   An unknown module or a failed write exits 2.
9. Decision 9: With `--activate`, a missing `session.json` is created, as `/deckrd module` does.
   A broken one gives status 2 and stays unchanged. The module directory is kept.

### Scope

- Applies to: natural-language module setup, request records, and every slug.
- Not decided here: the wording of error messages (decided in the implementation).

### Alternatives Considered

- Use status 1 for every setup failure.
  Rejected: the skill could not tell when to ask for another name.
- Keep titles in `Depends-on`.
  Rejected: a renamed title would break the reference.
- Fall back to a fixed slug such as `task`.
  Rejected: unrelated records would get the same name.
- Re-include record files in `.gitignore`.
  Rejected: the secret patterns would no longer protect the record directory.
- Remove words such as `api-key` from every slug.
  Rejected: the slug rule would depend on the ignore rules of one repository.
- Stop without creating a missing `session.json`.
  Rejected: the user consented to a switch that would then be lost.

### Rationale

Each value follows existing code or a decision record where one exists.
The secret patterns stay in force for every file.

### Consequences

- Positive:
  - Each case of module setup and recording has one expected result.
- Negative:
  - A record file name can differ from the words of the request.
- Revisit Trigger:
  - Renames for ignored names become frequent, or summaries often give an empty slug.

### Related

- specifications/specifications-module.md: R-001, R-002, R-009
- specifications/specifications-recording.md: R-005, R-018, R-024
- decision-records.md: DR-05, DR-18, DR-34, DR-57

---

## DR-62: Keep index creation and the module library minimal

**Phase**: review-harden
**Status**: Accepted

### Context

Index creation, seeding, the shared module library, and the `tasks.md` check have open cases.

### Decision

1. Decision 1: Index creation leaves an existing index file unchanged, with status 0 as the result.
   This includes a broken or stale value. `module.sh` then also exits 0.
2. Decision 2: `module.sh` creates the indexes before it updates `session.json`.
   When that fails, it exits 1 and does not register the module.
3. Decision 3: Seeding counts `T-xx` only in these lines.
   - A heading `## T-XX:`
   - A heading `#### T-XX-YY:`
   - A Case line `- [ ] **T-XX-YY-ZZ**` or its checked form
4. Decision 4: `module.lib.sh` takes every function of `module.sh` except four.
   These stay: `init_vars`, `show_usage`, `resolve_prog`, and `main`.
5. Decision 5: `module.lib.sh` loads after `bootstrap.lib.sh` alone.
   It sources its other libraries itself and sets defaults for the variables it reads.
6. Decision 6: `init.md` and `project.md` do not run `check-tasks-md.sh`.
7. Decision 7: Without a module argument, `check-tasks-md.sh` checks the active module.
   With no active module, it exits 0 and prints nothing.

### Scope

- Applies to: module creation in both plugins and the `tasks.md` check.
- Not decided here: the internal layout of the library (decided in the implementation).

### Alternatives Considered

- Fail module creation on a broken index.
  Rejected: the next numbering call already reports it with the path.
- Correct a stale index at creation.
  Rejected: NUM R-014 already corrects it at the next call.
- Count every `T-xx` text.
  Rejected: a reference in a summary or `Origin:` line would raise the number.
- Move only the functions that `setup-module.sh` calls.
  Rejected: related validation would be split between two files.
- Fail the check when no module is active.
  Rejected: `status` would stop in a new project.

### Rationale

One place reports index errors, and the refactoring changes no behavior.

### Consequences

- Positive:
  - Module creation never changes an existing number.
- Negative:
  - A broken index is noticed only when a number is requested.
  - After an index failure, the user reruns `module.sh` with `--force`.
- Revisit Trigger:
  - Users often meet broken indexes long after module creation.

### Related

- specifications/specifications-numbering.md: R-005, R-006, R-013, R-014
- specifications/specifications-numbering.md: R-020
- decision-records.md: DR-13, DR-51, DR-60

---

## DR-63: Fix the outcomes of task generation and rename

**Phase**: review-harden
**Status**: Accepted

### Context

Generation and rename leave open who checks, what a failure keeps, and what the session records.

### Decision

1. Decision 1: `finalize-tasks.sh` checks these points before numbering.
   - Case IDs are unique.
   - Each Case has Target, Scenario, and Expected.
   - Each Scenario is under a category heading.
   - Normal, Error, and Edge Cases all exist.
   - A Test Target has at most 40 Scenarios.

   The agent checks for a single input and for traceability to the specifications.
2. Decision 2: A failed AI call is not retried automatically. The command ends with an error.
   - Nothing is written under `tasks/` and no number is taken.
   - The outputs that passed and the list of failed units stay in `<temp_dir>`.
   - The report names each failed unit, its reason, and the retry command.
   - `/deckrd tasks --retry` generates only the failed units, checks all outputs, and then writes.
   - `--retry` fails when a specification or implementation plan changed after the failed run.
   - A run without `--retry` discards the kept outputs.
   - bdd-coder keeps a failed Scenario or checklist in its progress record. `--resume` restarts it.
3. Decision 3: An ID is provisional only when a defining line of the same file holds it.
   Every other ID stays unchanged. The prompt forbids citing existing tasks by ID.
4. Decision 4: When a rename fails partway, earlier renames stay, with status 1 from the script.
   It reports renamed and remaining modules. A rerun renames the rest.
5. Decision 5: `update.sh` exits 1 on a rename conflict.
6. Decision 6: A rename changes only the frontmatter `source:` value, and adds it when absent.
   The body stays byte-identical.
7. Decision 7: A recorded list names `tasks.md` when its `tasks_md` file name is `tasks.md`.
8. Decision 8: `documents.tasks` is a list of file names.
   A rename turns the string into a list with the new name.
   `--force` appends new names and keeps earlier ones.
   A failed write leaves the list unchanged.

### Scope

- Applies to: `/deckrd tasks`, `/deckrd rev --to tasks`, and `/deckrd update`.
- Not decided here: the wording of the generation prompt (decided in the implementation).

### Alternatives Considered

- Let the agent run every check.
  Rejected: structural checks could not be tested.
- Retry a failed call once without asking.
  Rejected: the cause would stay unseen, and the run time would be unclear.
- Keep nothing and generate every file again.
  Rejected: passing files would cost their generation time again.
- Restore earlier renames after a failure.
  Rejected: the restore is a second path that can also fail.
- Drop earlier names from `documents.tasks` on `--force`.
  Rejected: the superseded files still exist.

### Rationale

A failure keeps the state easy to see, and a rerun finishes the work.

### Consequences

- Positive:
  - Script checks give the same result for the same output.
- Negative:
  - A cited existing ID is replaced when the file defines the same provisional ID.
  - A partial rename leaves modules in two forms until the rerun.
- Revisit Trigger:
  - A wrong replacement of a cited ID is observed.

### Related

- specifications/specifications-numbering.md: R-018, R-019, R-021, R-022
- specifications/specifications-numbering.md: R-025
- decision-records.md: DR-42, DR-46, DR-48, DR-54
- decision-records.md: DR-58

---

## DR-64: Fix the interfaces of resolution and detailed task list scripts

**Phase**: review-harden
**Status**: Accepted

### Context

DR-60 names the scripts but leaves their arguments, outputs, and statuses open.

### Decision

1. Decision 1: Status 0 means success. Status 1 means the input or a record rule rejects the call.
   Status 2 means a module or file cannot be read or written. Errors go to stderr.
   A leftover `tasks.md` gives status 1. An unknown module gives status 2.
   - `find-task.sh <ID> [<module>]` prints `TASK: <ID> | <ns>/<module> | <path>` per item.
   - `create-tasklist.sh <ID> <ns>/<module> <summary>` prints `TASKLIST: <path>`.
     It prints `STATUS: complete` when nothing is left.
   - `create-checklist.sh <tasklist> <ID>` reads content from stdin and prints `CHECKLIST: <path>`.
   - `mark-done.sh <record> <Scenario ID> [--run-done]` reads `<Case ID> <status>` lines.
   - `check-resume.sh` prints `TASKLIST:` and `CHECKLIST:` lines, or `STATUS: nothing`.
2. Decision 2: Static checks require the script names and `<ns>/<module>/temp/`.
   A bare `tasks.md` is allowed only on a line with `/deckrd update` or `check-tasks-md`.
3. Decision 3: `mark-done.sh` and `create-checklist.sh` exit 2 for a missing file.
   They exit 1 for an ID that the file does not hold. Neither changes or creates a file.
4. Decision 4: One invocation makes one detailed list that holds every resolved item in order.
   A range or wildcard skips finished items. One named item is kept even when finished.
5. Decision 5: A target with some checked Cases has the Task Summary status `in progress`.
6. Decision 6: A resumed run checks every file in the `Task file` fields of its list.
7. Decision 7: `create-tasklist.sh` replaces `bdd_coder` with the list path and `in-progress`.
   The other fields start as `null`. `mark-done.sh --run-done` sets the status to `done`.
   With no `session.json`, both warn and continue.
   The orchestrator calls both scripts, so it stays the only writer of the record.
8. Decision 8: Each item keeps the fields of the existing `tasklist.tpl.md`.
   `Target` holds the parent `T-xx`.
   `Record` holds the basic task list path, or `-`.
   `Task file` holds the path of the file that holds the parent.

### Scope

- Applies to: the five bdd-coder scripts for resolution, lists, completion, and resume.
- Not decided here: how tests fix random names (decided in the implementation).
- The existing procedure still writes `item`, `checklist`, `queue`, and `index`.

### Alternatives Considered

- Give each error its own status, as `find-n-tasklist.sh` does.
  Rejected: the message already names the error.
- Make one detailed list per item of a range.
  Rejected: the existing multi-task run queues the items of one list.
- Let the orchestrator write the list path by hand.
  Rejected: DR-46 requires a function or script for each record change.
- Store only the parent ID in an item.
  Rejected: a resumed run could not find the task file.

### Rationale

The forms follow the line outputs and the session entry that bdd-coder already uses.

### Consequences

- Positive:
  - Tasks can assert exact statuses and output lines.
- Negative:
  - Two writers update the `bdd_coder` entry until the other fields move to scripts.
- Revisit Trigger:
  - A caller needs to tell rejected inputs apart without reading the message.

### Related

- specifications/specifications-recording.md: R-009, R-014, R-015, R-022
- specifications/specifications-recording.md: R-026
- decision-records.md: DR-20, DR-43, DR-46, DR-60

---

## DR-65: Fix the outcomes of duplicate check, renumbering, and gap addition

**Phase**: review-harden
**Status**: Accepted

### Context

The rules give no statuses, answer format, or precedence for several repair cases.

### Decision

1. Decision 1: `check-dup-ids.sh` exits 0 with no duplicate or no module.
   It exits 1 for a duplicate or a leftover `tasks.md`. It exits 2 on a read failure.
2. Decision 2: `renumber-ids.sh <ns>/<module> <file>...` reads answers from stdin.
   `FOLLOW: T-01 N-001 N-002` names the lists that follow.
   `FOLLOW: T-01 -` means that no list follows.
   A needed but missing line prints `ASK: T-01 N-001 N-002`.
3. Decision 3: A rejected request changes nothing, with status 1 as the result.
   This covers an unreported or unknown file, and a missing answer.
   It also covers a gap whose Target is not in exactly one task file.
   A gap that was already added exits 0.
4. Decision 4: `renumber-ids.sh` takes every number before it changes a file.
   When one number fails, it exits 2 and changes no file. Taken numbers stay as gaps.
5. Decision 5: A duplicate file number takes precedence over a repeated `T-xx`.
   The file is renamed and every task takes its own number.
   The user is asked which lists follow the later task. The other lists follow the first task.
6. Decision 6: A renamed file also gets new IDs in summary rows and `Origin:` lines.
   When the file name stays, only the later task and its summary row change.
   The n-th summary row of an ID belongs to the n-th task with that ID.
7. Decision 7: `renumber-ids.sh` replaces a renamed file name in `documents.tasks`.
   It keeps the `bdd_coder` record.
   It warns when an unfinished record uses a renamed file or a renumbered ID.
8. Decision 8: A gap that matches an existing Case prints `STATUS: reused` and takes no number.
   The match uses the origin ID, category, input, and expected result.
9. Decision 9: The gap's Target is the first `Target:` value under its origin task.
   With none, it is the heading name. A task file matches on the exact name.
   Surrounding spaces and backticks are removed first. Case matters.
10. Decision 10: Target matching ignores superseded tasks.
11. Decision 11: One invalid, unmatched, or ambiguous gap line stops the whole call.
    Lines with an `N-` origin are skipped and the other lines are added.
12. Decision 12: A gap task keeps the block format and summary row of the id-manager role.
    Each destination file gets one new task. Its number comes from the `task-id` index.

### Scope

- Applies to: the quality gate check, user-directed renumbering, and gap addition.
- Not decided here: rollback after a failed file write (decided in the implementation).

### Alternatives Considered

- Pass the answer as repeated options.
  Rejected: `args.lib.sh` keeps one value per option.
- Restore earlier numbers when one index fails.
  Rejected: a gap is safe, and an index rollback could cause reuse.
- Apply RES R-030 first and keep the file name.
  Rejected: the reported file number would stay duplicated.
- Add the valid gap lines and report the rest.
  Rejected: the current role rejects the whole call.

### Rationale

The choices keep the all-or-nothing checks of the current add-gaps role.

### Consequences

- Positive:
  - A rejected request leaves every record and index as it was.
- Negative:
  - One bad gap line delays all the other gaps.
  - A failed renumbering can leave number gaps.
- Revisit Trigger:
  - A list is found to follow the wrong task after a repair.

### Related

- specifications/specifications-resolution.md: R-014, R-016 to R-020, R-025, R-027
- specifications/specifications-resolution.md: R-030
- decision-records.md: DR-23, DR-24, DR-30, DR-39
- decision-records.md: DR-54

---

## DR-66: State how cases without a full script test are verified

**Phase**: review-harden
**Status**: Accepted

### Context

Some cases check an agent role or an ignore rule.
A plain `it()` case can pass there without testing anything.

### Decision

1. Decision 1: ID assignment gets no new script. Running the role on a fixture checks it.
2. Decision 2: Ignore rule cases run `git check-ignore --no-index`.
   Status 0 means ignored. Status 1 means not ignored.
3. Decision 3: The check that `review` stops on `tasks.md` moves to a "Manual Checks" section.
   It is not counted as an `it()` case.

### Scope

- Applies to: ID assignment, the `review` stop check, and every case that runs `git check-ignore`.
- Not decided here: how often manual checks are run (decided at release).

### Alternatives Considered

- Add a script for ID assignment.
  Rejected: `get-reserved-id.sh` already makes every index change.
- Run `git check-ignore` without `--no-index`.
  Rejected: a tracked file is never reported as ignored.
- Keep the `review` stop check in the `it()` list.
  Rejected: ShellSpec cannot run the agent command.

### Rationale

Each case then states a check that can actually fail.

### Consequences

- Positive:
  - A passing test means that the rule was tested.
- Negative:
  - Manual checks are not run by CI.
- Revisit Trigger:
  - A manual check fails after a release, or agent commands become testable.

### Related

- specifications/specifications-numbering.md: R-020
- decision-records.md: DR-46

---

## DR-67: Pass content to the record writing scripts on standard input

**Phase**: review-harden
**Status**: Accepted

### Context

`write-tasks.sh` and `append-gap-task.sh` had no input form, so tests could not build their input.

### Decision

1. Decision 1: Both scripts take the module as an argument and read the content from standard input.
2. Decision 2: The input of `write-tasks.sh` holds one section per file.
   A line `=== <file name>` starts each section.
3. Decision 3: The input of `append-gap-task.sh` is the `GAPS:` lines in their existing form.

### Scope

- Applies to: the two scripts that write task records.
- Not decided here: the wording of error messages (decided in the implementation).

### Alternatives Considered

- Pass the content as files.
  Rejected: the caller would have to create and remove temporary files.
- Call `write-tasks.sh` once per file.
  Rejected: the check of all content before the first write would be lost.

### Rationale

The checklist and renumbering scripts already read standard input.

### Consequences

- Positive:
  - A test can build the input of each script in one here-document.
- Negative:
  - A content line that starts with three equals signs cannot be told apart from a section line.
- Revisit Trigger:
  - Record content needs a line that starts with three equals signs.

### Related

- specifications/specifications-recording.md: R-029
- specifications/specifications-resolution.md: R-019, R-020
- decision-records.md: DR-60, DR-61, DR-65

---

## DR-68: Fix the remaining call forms, lock names, and retry storage

**Phase**: tasks
**Status**: Accepted

### Context

Some call forms, the lock names, and the retry storage were still open, so tests could not set them.

### Decision

1. Decision 1: `finalize-tasks.sh` takes the module as an argument, and `--force` adds tasks.
   It reads the outputs from standard input, with one `=== <unit name>` line before each.
2. Decision 2: `create_index_files` takes the module directory as its only argument.
3. Decision 3: `check-resume.sh` takes no argument and reads the progress record.
4. Decision 4: `check-dup-ids.sh` takes no argument and examines every module.
5. Decision 5: A lock file is the index file name followed by `.lock`, in the module `temp/`.
   `DECKRD_LOCK_WAIT` shortens the wait, in seconds. It cannot raise the limit above 180.
6. Decision 6: A failed run keeps its files in `<temp_dir>/deckrd-work/<namespace>/<module>/retry/`.
   - Each passed output is stored as `<unit name>.md`.
   - `failed.txt` holds one failed unit per line: the name, a tab, and the reason.

### Scope

- Applies to: the deckrd and bdd-coder scripts and libraries named in the decisions.
- Not decided here: the wording of reasons and error messages (decided in the implementation).

### Alternatives Considered

- Pass generated outputs to `finalize-tasks.sh` as files.
  Rejected: the other record writing scripts read standard input (DR-67).
- Let `check-resume.sh` take a list path.
  Rejected: the progress record already holds it.
- Keep the retry files under `tasks/`.
  Rejected: a failed run writes nothing under `tasks/` (DR-63).

### Rationale

Each form follows an existing script or record, so no new kind of input is added.

### Consequences

- Positive:
  - Every test can state its call and its file paths.
- Negative:
  - An output line that starts with three equals signs cannot be told apart from a unit line.
- Revisit Trigger:
  - A caller needs to check only one module for duplicates.

### Related

- specifications/specifications-numbering.md: R-003, R-004, R-034
- decision-records.md: DR-56, DR-63, DR-64, DR-67

---

## DR-69: Fix rename of ignored names, generation calls, and record inputs

**Phase**: review-harden
**Status**: Accepted

### Context

A module whose name the ignore rules match could not be renamed from `tasks.md`.
Some call forms and exit statuses that tests need were also open.

### Decision

1. Decision 1: When the ignore rules match the file name of a rename, the slug is `tasks`.
   The frontmatter `summary` keeps the module name.
2. Decision 2: `generate-doc.sh` takes one `--unit <name>` per unit, and `--retry` for a retry.
   It puts the outputs in the retry directory of the module.
3. Decision 3: `finalize-tasks.sh` exits 1 when a check fails.
   It exits 2 when numbering or writing fails.
4. Decision 4: `clear_superseded_record` reads `tasks_md` of the list and the `Task ID` of each item.
5. Decision 5: `write-tasks.sh` writes each section unchanged under the given file name.
   The caller builds the slug with `make_slug`.

### Scope

- Applies to: task file rename, task generation, the progress record, and request records.
- Not decided here: the wording of error messages (decided in the implementation).

### Alternatives Considered

- Stop the rename and leave `tasks.md` in place.
  Rejected: every module command would stop for that module with no way out.
- Let `write-tasks.sh` build file names and items.
  Rejected: its input already holds both, so the content would be built twice.
- Use one failure status for `finalize-tasks.sh`.
  Rejected: the caller could not tell a bad output from a broken record.

### Rationale

Each choice follows an existing format or status convention.

### Consequences

- Positive:
  - Every module can be migrated.
- Negative:
  - A renamed file of an ignored module name no longer shows the module in its name.
- Revisit Trigger:
  - Two such files make users unable to tell modules apart.

### Related

- specifications/specifications-numbering.md: R-019, R-021, R-042
- decision-records.md: DR-53, DR-61, DR-63, DR-68

---

## DR-70: Allow digits after the first letter of a module name and reject `.` - 2026-12-18 08:13:52

**Phase**: tasks
**Status**: Accepted

### Context

The numbering library accepted module names such as `ns/..`, `../..`, and `./mod`.
It required only two non-empty parts around one `/` that point to an existing directory.
Files could therefore be created outside the intended folder.

REQ-C-003 limits a module name to lowercase `a-z`, `-`, and `_`.
Users want to use digits in names.

### Decision

1. Decision 1: Both `<namespace>` and `<module>` match `^[a-z][a-z0-9_-]*$`.
   A name starts with a lowercase letter.
   Later characters are lowercase letters, digits, `-`, or `_`.
   `.` is rejected.
2. Decision 2: The rule of Decision 1 applies to module names as a whole.
   Module creation and module name inference use it, as does the numbering library.
   It revises REQ-C-003.
3. Decision 3: The numbering library handles a module argument with two separate functions.
   One function normalizes the argument. It turns `\` into `/`.
   It returns `<namespace>` and `<module>` separately, or only the module for a bare `<module>`.
   The other function checks a name against the rule of Decision 1.
4. Decision 4: `get_reserved_id` accepts only the `<namespace>/<module>` form.

### Scope

- Applies to: every module name, and the module argument of the numbering library.
- Not decided here:
  - The exit status and error message for a name that breaks the rule → specifications-numbering.md

### Alternatives Considered

- Allow a leading digit (`^[a-z0-9][a-z0-9_-]*$`).
  Rejected: it conflicts with the rule that a module name starts with a letter.
- Allow `.` between characters of a name, such as `a.b.c`, while rejecting `a.` and `.b`.
  Rejected: names do not need `.`.

### Rationale

The rule lets users use digits and keeps the existing condition that a name starts with a letter.
That condition is in `specifications-module.md` R-002.
A name that matches the rule cannot be `.` or `..`, and holds no path separator.

### Consequences

- Positive:
  - A module name can hold digits after its first letter.
  - A name such as `..` cannot lead the numbering library outside the intended folder.
- Negative:
  - A name cannot start with a digit or hold `.`.
  - The character rules that exclude digits have to be revised, including the one in REQ-F-021.
- Revisit Trigger:
  - A module name needs `.` or a leading digit.

### Related

- requirements/requirements.md: REQ-C-003
- requirements/requirements.md: REQ-F-003
- requirements/requirements.md: REQ-F-021
- specifications/specifications-module.md: R-001, R-002, R-011
- specifications/specifications-numbering.md: R-001
- decision-records.md: DR-15

---

## DR-71: Reject an invalid `DECKRD_LOCK_WAIT` value at startup with status 1 - 2026-12-18 08:43:46

**Phase**: tasks
**Status**: Accepted

### Context

An invalid value of `DECKRD_LOCK_WAIT` is not reported as a wrong setting.
The variable shortens the wait for the lock, in seconds (DR-68 Decision 5).

The bootstrap library does not check the value.
The numbering library does not load the bootstrap library.
It reads the value as an arithmetic expression.
While another call holds the lock, values such as `abc` or `08` make a numbering call fail at once.
The call then reports that it cannot lock the index, and does not name the variable.
A value such as `1+1` is evaluated as a number.

### Decision

An invalid value of `DECKRD_LOCK_WAIT` is an error with status 1.
It is not ignored, and the default wait is not used in its place.

1. Decision 1: A valid value is `0`, or a string of digits that does not start with `0`.
   - Examples of invalid values are:
     - `abc`
     - `08`
     - `-1`
     - `1.5`
     - `1+1`
   - An unset or empty variable means the default of 180 seconds.
   - A valid value above 180 is still capped at 180 (DR-68 Decision 5).
   - The value is never evaluated as an arithmetic expression.
2. Decision 2: The bootstrap library of both plugins checks the value at startup.
   - Its initialization calls the function `validate_environment`.
   - An invalid value ends the startup with status 1, before anything runs.
   - Every command that loads the bootstrap library stops, including a command that takes no lock.
   - `DECKRD_LOCK_WAIT` is the only setting that this DR adds to the check.
3. Decision 3: The numbering library initializes itself through the bootstrap library.
   Every script that uses the numbering library therefore gets the startup check.
4. Decision 4: The public functions of the numbering library call the same `validate_environment`.
   - The functions are `get_reserved_id` and `create_index_files`.
   - On an invalid value, they fail with status 1 before anything is created or changed.
   - They fail whether or not another call holds the lock.
   - The check has one definition.

An error on standard error names the variable, at startup and in the public functions.

### Scope

- Applies to:
  - every command that loads the bootstrap library, in both plugins
  - every script that uses the numbering library
- Not covered: a script that neither loads the bootstrap library nor uses the numbering library.
- Not decided here:
  - The wording of the error message → the implementation
  - The order of the check in the numbering rules → specifications-numbering.md §Decision Rules
  - Checks of other settings → a later DR, when one is needed

### Alternatives Considered

- Ignore an invalid value and wait the default of 180 seconds.
  Rejected: the user would not learn that the setting is wrong.
- Check the value only in the public functions of the numbering library.
  Rejected: the error would appear only after a command has started its work.
- Check the value only at startup.
  Rejected: the value can change after startup.

### Rationale

A wrong setting has to stop a command before the command does any work.
The startup check does that.
The public functions repeat the check because the value can change after startup.
One definition keeps the two checks equal.

The numbering library initializes itself through the bootstrap library.
Its users then get the same startup check as other scripts.

Status 1 is already the status of an argument error.
A lock that is not obtained keeps status 2, so a caller can tell the two failures apart.

### Consequences

- Positive:
  - The error names the setting to correct.
  - A command does not start its work with an invalid value.
- Negative:
  - A command that takes no lock also stops on an invalid value.
  - With a free lock, a numbering call with an invalid value now fails instead of issuing a number.
  - The numbering library depends on the bootstrap library.
- Revisit Trigger:
  - A user needs a form of value that Decision 1 rejects.
  - Users need a command that takes no lock to run despite an invalid value.

### Related

- requirements/requirements.md: REQ-F-033
- specifications/specifications-numbering.md: R-001
- specifications/specifications-numbering.md: R-004
- specifications/specifications-numbering.md: R-029
- decision-records.md: DR-56
- decision-records.md: DR-68

---

## DR-72: Make numbering index-first and fail on a duplicate ID without changing the index - 2026-12-21 12:19:18

**Phase**: tasks
**Status**: Accepted
**Supersedes**: DR-13（Decision 6）

### Context

The numbering library of both plugins (`reserved-id.lib.sh`) scans the file list on every call.
It compares the highest existing number with the index.
When the index is not above that number, the call fails once.
It also sets the index to the highest number plus 1 (DR-13 Decision 6).

Task lists (`N-`) and tasks (`task-` and `T-`) both use a numeric index.
The index is therefore the main source of the next number.
The files are needed only to create or correct the index and to confirm a duplicate.

The scan on every call has two costs.
It repeats work that the index already answers.
It also makes one failure part of the normal path.
That failure changes the index file (DR-13 Consequences).

### Decision

The numbering is index-first.

1. Decision 1: The normal call reads the index and issues that number.
   It then stores the number plus 1 as the new index.
   It does not scan the file list.
2. Decision 2: When the index is missing or broken, a correction creates or corrects it.
   - The corrected value is the highest existing number of that kind plus 1, or 1 when none exists.
   - The correction prints a message on standard error.
   - The call then continues and issues a number from the corrected index.
3. Decision 3: At issue time, the call checks for an existing file with the number to be issued.
   - If it exists, the number is an ID duplicate.
   - The call fails with status 2 and issues no number.
   - The index stays unchanged.
4. Decision 4: An ID duplicate is never corrected automatically.
   The user repairs it, and the call does not guess.

### Scope

- Applies to:
  - the numbering of all three kinds in both plugins
  - the correction of a missing or broken index
- Replaces: DR-13 Decision 6 only.
  DR-13 Decisions 1 to 5 stay in force.
- Not decided here:
  - The function names → the implementation
  - The split of the library specification by responsibility → specifications-numbering.md
  - The wording of the standard error messages → the implementation

### Alternatives Considered

- Keep scanning on every call and compare with the index (DR-13 Decision 6).
  Rejected: the index is already the main source.
  The scan repeats its work on each call.
- Correct an ID duplicate automatically (Decision 2).
  Rejected: it repairs the failure silently.
  This conflicts with the policy of DR-13.
  That policy is that numbering stops instead of guessing or repairing.
- Fail on a duplicate and also correct the index.
  Rejected: the call would change the index on a failure.
  The user would not see the duplicate again.

### Rationale

The index holds the next number, so reading it answers the common call.
The files are consulted at only two points.
One is when the index must be created or corrected.
The other is when the number to issue is confirmed.

A duplicate shows that two sources disagree.
The call stops and leaves the index unchanged.
The user sees the same failure until it is repaired.
This keeps the policy of DR-13: the library never guesses a number.

A missing or broken index has no value to trust.
The files are then the only source, so the correction is safe and is reported on standard error.

### Consequences

- Positive:
  - A normal call does not scan the file list.
  - A failed call never changes the index.
  - A duplicate is reported by every call until the user repairs it.
- Negative:
  - A stale index is no longer corrected by a failure of its own.
    It is noticed when the number to issue already exists as a file.
  - A stale index that points at a free number is not noticed.
  - The requirement text for the stale index (REQ-F-018 and AC-030) needs revision.
- Revisit Trigger:
  - A stale index that points at a free number leads to a number that the user finds wrong.
  - Users often meet an ID duplicate that a scan on every call would have prevented.

### Related

- requirements/requirements.md: REQ-F-018
- requirements/requirements.md: AC-030
- specifications/specifications-numbering.md: R-005
- specifications/specifications-numbering.md: R-006
- specifications/specifications-numbering.md: R-014
- specifications/specifications-numbering.md: R-028
- decision-records.md: DR-13
- decision-records.md: DR-62

---

## DR-73: Require WSL on Windows for shell tests, check scripts, and changed-script verification - 2026-12-25 08:40:35

**Phase**: tasks
**Status**: Partially superseded by DR-74（Decision 4: `SHELLSPEC_NO_WSL` ban, `runners/`）

### Context

Before this decision, the two plugin test check scripts can run in Git Bash on Windows.
The scripts are `check-test-ids.sh` and `check-test-abbrs.sh`.
Git Bash is slower than WSL and leaves more processes behind.

The check scripts try WSL first.
When WSL cannot run them, they print one notice line and run in Git Bash.
Setting `DECKRD_NO_WSL=1` runs them in Git Bash without a notice.

The shell test runner already stops with an error when WSL cannot run.
It still accepts `SHELLSPEC_NO_WSL=1`, which runs the tests outside WSL.

BDD implementation also runs modified or added scripts directly to verify their behavior.

### Decision

On Windows, the scripts run for BDD implementation and verification require WSL.
They are the following three:

- shell tests
- the two plugin test check scripts
- modified or added shell scripts, when they are run to verify their behavior

1. Decision 1: When WSL cannot run shell tests or check scripts, they fail with an error.
   The error tells how to fix the problem.
   They never fall back to Git Bash.
2. Decision 2: No setting runs the check scripts in Git Bash on Windows, so `DECKRD_NO_WSL` is removed.
   A check script that already runs inside WSL does not enter WSL again.
3. Decision 3: The command watcher `run-watched.sh` does not forward commands to WSL by itself.
   Shell tests enter WSL through the test runner, and each check script re-runs itself in WSL.
4. Decision 4: The shared test runner directory `runners/` is not changed.
   Agents and documents must not use `SHELLSPEC_NO_WSL`.
5. Decision 5: Code does not enforce the verification-run requirement for modified or added scripts.
   It is a written rule in the rule documents.
6. Decision 6: WSL rules distributed with the plugins cover only the three kinds of runs listed above.
7. Decision 7: AI calls do not require WSL.
   They include `codex exec` and AI runs through `generate-doc.sh`.
   A modified script that calls an AI is verified by tests with a fake AI run in WSL.
   Real AI calls may run outside WSL.

### Scope

- Applies to, on Windows:
  - shell tests
  - `check-test-ids.sh`
  - `check-test-abbrs.sh`
  - modified or added shell scripts, when they are run to verify their behavior
- Unchanged: behavior on Linux, macOS, and inside WSL.
- Not decided here:
  - The wording of the error messages → decided in implementation.
  - The wording of the written rule for verification runs → the rule documents (Issue #425).
  - WSL for other script runs, such as `check-dup-ids.sh` → a later DR, when one is needed.

### Alternatives Considered

- Keep Git Bash as a fallback.
  Rejected: a user can miss the notice and use the slow shell.
- Change only the documents for shell tests and check scripts.
  Rejected: an agent can ignore a written rule.
- Require WSL for everything, including AI calls.
  Rejected: AI command line tools are not necessarily installed inside WSL.

### Rationale

The main reason is that Git Bash is slower and leaves more processes behind than WSL.
This record holds no measurement of either difference.

A failure with an error cannot be missed in the way a notice line can.

The command watcher runs any command, and forwarding would break commands such as `pnpm` or `codex`.
The `runners/` directory is kept identical with other repositories.
Projects with `node_modules` installed on the Windows side do not run in WSL.
Distributed rules therefore stay limited to the three kinds of runs.

Tests with a fake AI check the behavior of a script in WSL without an AI command line tool there.

### Consequences

- Positive:
  - On Windows, the check scripts no longer run in Git Bash without the user knowing.
  - Linux, macOS, and WSL users see no change.
- Negative:
  - This is a breaking change: the check scripts stop working on Windows without WSL.
  - Windows users have to install WSL with `bash`, `git`, `rg`, and `jq`.
  - The test runner still accepts `SHELLSPEC_NO_WSL`, so only a written rule forbids its use.
  - Only a written rule requires WSL for verification runs, so an agent can ignore it.
  - REQ-NF-003 still requires scripts to run in Git Bash.
    The prescribed test runs do not cover Git Bash.
- Revisit Trigger:
  - Git Bash stops being slower and stops leaving more processes behind than WSL.

### Related

- requirements/requirements.md: REQ-NF-003
- requirements/requirements.md: REQ-C-001
- GitHub Issue: #428
- GitHub Issue: #420
- GitHub Issue: #421
- GitHub Issue: #422
- GitHub Issue: #425

---

## DR-74: Run the listed exception specs also in Git Bash through one project script - 2026-12-25 08:58:56

**Phase**: tasks
**Status**: Accepted
**Supersedes**: DR-73 (Decision 4: the ban on `SHELLSPEC_NO_WSL`, `runners/`)

### Context

Some existing test cases run in Git Bash on Windows and are skipped in the normal run.
The normal run uses WSL (Windows Subsystem for Linux).

- `T-LIB-LAF-50`, `T-LIB-LAF-51`, and `T-SUB-RTP-19` need `cygpath`, which WSL does not provide.
- `T-LIB-LAF-46` needs a file system that ignores letter case.

DR-73 Decision 4 says that agents and documents must not use `SHELLSPEC_NO_WSL`.
That setting runs shell tests outside WSL.
The ban would leave agents unable to run these cases.

### Decision

The exception specs also run in Git Bash on Windows.

1. Decision 1: The project script `test:sh:gitbash` in `package.json` lists the exception specs.
   It runs only the listed specs, in Git Bash, with the `--gitbash` option of the test runner.
2. Decision 2: Agents may run tests outside WSL only through `test:sh:gitbash`.
   They do not set `SHELLSPEC_NO_WSL` themselves.
3. Decision 3: The rule is written in `.claude/rules/claude-rules/claude-rule-gitbash-tests.md`.
   It applies to this repository only.
   It is not part of the rule templates distributed with the plugins.
4. Decision 4: The Git Bash run is made in addition to the normal WSL run, not instead of it.
   It is made when a listed spec, or the script it tests, changes.
5. Decision 5: `--gitbash` sets `SHELLSPEC_NO_WSL=1`.
   It also puts the temporary directory under `%LOCALAPPDATA%\Temp`.
   It sets them only for that run, and it is an error on hosts other than Windows.
6. Decision 6: `runners/run-shellspec.sh` gets the `--gitbash` option.
   This is the only change to the shared test runner directory `runners/`.

### Scope

- Applies to: shell test runs of the exception specs on Windows, in this repository.
- Unchanged: the other parts of DR-73.
- Not decided here:
  - Which specs are listed later → the `test:sh:gitbash` script, under the rule file of Decision 3.
  - Git Bash runs for users of the distributed plugins → a later DR, when one is needed.

### Alternatives Considered

- Keep the ban, and have a person run the exception cases by hand.
  Rejected: agents would miss regressions in those cases.
- Put the list of exception specs in `docs/.deckrd/rules`.
  Rejected: that directory links to the templates distributed to plugin users.

### Rationale

The main reason is that agents can run the exception cases and detect regressions in them.
One script names the exception specs, so agents do not set `SHELLSPEC_NO_WSL` themselves.

The temporary directory is fixed because of a failure of `T-LIB-LAF-54`.
The case failed with a temporary drive that does not support hard links.

On 2026-12-25, `pnpm run test:sh:gitbash` ran 133 examples with no failures and no skips.

### Consequences

- Positive:
  - Agents can run the exception cases on Windows.
- Negative:
  - A change to a listed spec, or to the script it tests, needs a second test run on Windows.
  - Only a written rule requires the Git Bash run, so an agent can ignore it.
  - The list of exception specs is maintained by hand.
- Revisit Trigger:
  - The exception cases become able to run in WSL.

### Related

- requirements/requirements.md: REQ-NF-003
- requirements/requirements.md: REQ-C-001
- decision-records.md: DR-73
- GitHub Issue: #428

---

## Change History

| Date       | Version | Description                                                                                                                                                                                                 |
| ---------- | ------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-12-17 | 1.0.0   | Initial release with DR-01..DR-11                                                                                                                                                                           |
| 2026-12-17 | 2.0.0   | Add DR-12: Name detailed task lists `<slug>-<adjective>-<hash>` and make a new one on every run (supersedes DR-07)                                                                                          |
| 2026-12-17 | 3.0.0   | Add DR-13..DR-28 from the spec harden review (DR-17 supersedes DR-03 in part)                                                                                                                               |
| 2026-12-17 | 4.0.0   | Add DR-29..DR-38 (DR-29 supersedes DR-09 and DR-23 in part, DR-34 supersedes DR-05 in part)                                                                                                                 |
| 2026-12-17 | 5.0.0   | Add DR-39..DR-41 (DR-39 supersedes DR-29 in part, DR-41 supersedes DR-19 in part)                                                                                                                           |
| 2026-12-17 | 5.1.0   | Add DR-42: Assign numbers only after the generated tasks pass every check                                                                                                                                   |
| 2026-12-17 | 5.1.0   | Add DR-43: Judge a superseded progress record from the task list content                                                                                                                                    |
| 2026-12-17 | 5.1.0   | Add DR-44: Identify task file kinds and task states from the file content                                                                                                                                   |
| 2026-12-17 | 5.1.0   | Add DR-45: Bring the changes of both plugins into main at once                                                                                                                                              |
| 2026-12-17 | 5.1.0   | Add DR-46: Rewrite IDs with scripts that can be tested                                                                                                                                                      |
| 2026-12-17 | 5.2.0   | Add the branch layout and CI triggers to DR-45                                                                                                                                                              |
| 2026-12-17 | 5.3.0   | Widen DR-46 from ID rewrites to every file change                                                                                                                                                           |
| 2026-12-17 | 5.4.0   | Add DR-47: Use one task file form in every command that writes tasks                                                                                                                                        |
| 2026-12-17 | 5.4.0   | Add DR-48: Rename all modules at once with `update --update`                                                                                                                                                |
| 2026-12-17 | 5.4.0   | Add DR-49: Check the write-back target before a resumed run implements                                                                                                                                      |
| 2026-12-17 | 5.4.0   | Add DR-50: Put the superseded marker directly under the task heading                                                                                                                                        |
| 2026-12-17 | 5.4.0   | Add DR-51: Create index files without issuing a number                                                                                                                                                      |
| 2026-12-17 | 5.5.0   | Add DR-52: Make no detailed task list in `/deckrd tasks`                                                                                                                                                    |
| 2026-12-17 | 5.5.0   | Add DR-53: Build the deckrd task file slug from the module name                                                                                                                                             |
| 2026-12-17 | 5.5.0   | Add DR-54: Warn and keep an unfinished record on rename                                                                                                                                                     |
| 2026-12-17 | 5.6.0   | Add DR-55: Stop `rev --to tasks --force` on an existing task file                                                                                                                                           |
| 2026-12-17 | 5.6.0   | Add DR-56: Bound the lock wait at 3 minutes                                                                                                                                                                 |
| 2026-12-17 | 5.7.0   | Add DR-57: Use one form for every slug                                                                                                                                                                      |
| 2026-12-17 | 5.8.0   | Add DR-58: Split the deckrd tasks into several task files                                                                                                                                                   |
| 2026-12-17 | 5.9.0   | Add DR-59: Create the task files on `--force` when none exists                                                                                                                                              |
| 2026-12-17 | 5.10.0  | Add DR-60: Name the scripts and share the module functions in a library; add DR-61 to DR-67 for the open items (harden review)                                                                              |
| 2026-12-17 | 5.10.1  | Name the manual checks of DR-66 without task IDs                                                                                                                                                            |
| 2026-12-17 | 5.11.0  | Add DR-68: Fix the remaining call forms, lock names, and retry storage                                                                                                                                      |
| 2026-12-18 | 5.12.0  | Add DR-69: Fix rename of ignored names, generation calls, and record inputs                                                                                                                                 |
| 2026-12-18 | 5.13.0  | Add DR-70: Allow digits after the first letter of a module name and reject `.`                                                                                                                              |
| 2026-12-18 | 5.14.0  | Add DR-71: Reject an invalid `DECKRD_LOCK_WAIT` value at startup with status 1                                                                                                                              |
| 2026-12-21 | 6.0.0   | Add DR-72: Make numbering index-first and fail on a duplicate ID without changing the index (supersedes DR-13)                                                                                              |
| 2026-12-25 | 7.0.0   | Add DR-73: Require WSL on Windows for shell tests, check scripts, and changed-script verification; add DR-74: Run the listed exception specs also in Git Bash through one project script (supersedes DR-73) |
| 2026-12-25 | 7.1.0   | Change DR-74: the exception specs run through the `--gitbash` option added to the test runner                                                                                                               |

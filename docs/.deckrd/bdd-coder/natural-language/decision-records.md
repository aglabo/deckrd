---
title: "Decision Records: bdd-coder/natural-language"
module: "bdd-coder/natural-language"
status: Draft
version: 2.0.0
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

- Status: Proposed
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

- Status: Proposed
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

- Status: Proposed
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

## Change History

| Date       | Version | Description                                                                                                        |
| ---------- | ------- | ------------------------------------------------------------------------------------------------------------------ |
| 2026-12-17 | 1.0.0   | Initial release with DR-01..DR-11                                                                                  |
| 2026-12-17 | 2.0.0   | Add DR-12: Name detailed task lists `<slug>-<adjective>-<hash>` and make a new one on every run (supersedes DR-07) |

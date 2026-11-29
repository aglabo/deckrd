---
title: "Task List"
source: "{{ SOURCE }}"
module: "{{ MODULE }}"
task_id: "{{ TASK_ID }}"
tasks_md: "{{ TASKS_MD }}"
created: "{{ YYYY-MM-DD HH:MM:SS }}"
---

<!-- markdownlint-disable line-length -->

> This task list is orchestrator state for bdd-coder.
> Each item is one task: one Scenario, or one Case for a Case ID input. It makes exactly one checklist, at its `Checklist` path.
> Never pass this file to checklist-builder or bdd-coder. Pass only the values of one item.

<!--
source:   tasks | natural-language
module:   <namespace>/<module> the list belongs to; "-" when there is no module
task_id:  <ID> of the list file name (T-XX, T-XX-YY, or T-XX-YY-ZZ) when source is tasks; "-" otherwise
tasks_md: path to tasks.md when source is tasks; "-" otherwise
Checkbox:   [x] only when Status is done; [ ] for every other Status
Task ID:    ID of the item (T-XX-YY, T-XX-YY-ZZ, or N-XX-YY); nothing follows it on its line
Target:     parent Target ID (T-XX or N-XX)
Handoff:    T- item: short form in backticks, such as `T01-02`; N- item: indented block quote below the field
Scope:      <scope> of the list
Checklist:  <temp_dir>/checklist/<scope>/<Task ID>.checklist.md
Depends-on: item IDs (L-XX) that must be done first; "-" when there are none
Status:     pending | needs-split (<Case ID> has <N> inputs) | done | removed (not in tasks.md)
-->

## Items

- [ ] **L-01**: {{ ITEM_TITLE }}
  - Task ID: {{ ITEM_TASK_ID }}
  - Target: `{{ TARGET_ID }}`
  - Handoff: {{ HANDOFF }}
  - Scope: `{{ SCOPE }}`
  - Checklist: `{{ CHECKLIST }}`
  - Depends-on: {{ DEPENDS_ON }}
  - Status: {{ STATUS }}

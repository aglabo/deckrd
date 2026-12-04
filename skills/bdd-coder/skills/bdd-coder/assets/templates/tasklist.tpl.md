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
> Each item is one task: its `Handoff` makes exactly one checklist.
> Never pass this file to checklist-builder or bdd-coder. Pass only the `Handoff` of one item.

<!--
source:   tasks | natural-language
module:   <namespace>/<module> the list belongs to; "-" when there is no module
task_id:  Target ID (T-XX), or Case ID (T-XX-YY-ZZ) for a Case list, when source is tasks; "-" otherwise
tasks_md: path to tasks.md when source is tasks; "-" otherwise
Status:   pending | needs-split (<reason>) | done | removed (not in tasks.md)
-->

## Items

- [ ] **L-01**: {{ ITEM_TITLE }}
  - Task ID: `{{ ITEM_TASK_ID }}`
  - Target: `{{ TARGET_NAME }}`
  - Handoff: {{ HANDOFF }}
  - Scope: `{{ ITEM_SCOPE }}`
  - Checklist: `{{ CHECKLIST_PATH }}`
  - Depends-on: {{ DEPENDS_ON }}
  - Status: {{ STATUS }}

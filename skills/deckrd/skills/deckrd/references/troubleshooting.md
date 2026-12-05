---
title: Deckrd Troubleshooting
description: Common deckrd command failures, their causes, and how to recover
---

## Deckrd Troubleshooting

**Session not found**
Cause: `init` not run, or wrong directory.
Solution: Run `/deckrd init <project> <project-type>` first.

**Command out of order**
Cause: e.g. `spec` before `req`.
Solution: Check `/deckrd status`, then run the correct next command.

**Gate Rule violation**
Cause: The previous step's document is missing.
Solution: Complete that step first (`/deckrd status`).

**Document generation times out**
Cause: The AI CLI exceeded the timeout (default 300 seconds).
Solution: Set `DECKRD_AI_TIMEOUT` (seconds, e.g. `600`) and re-run.

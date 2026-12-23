---
title: shared-copies
test_scope: SHR
owns:
  - skills/bdd-coder/skills/bdd-coder/scripts/__tests__/integration/shared-copies.integration.spec.sh
  - skills/bdd-coder/skills/bdd-coder/scripts/libs/*.lib.sh
  - skills/bdd-coder/skills/bdd-coder/assets/dic/*.dic
---

## shared-copies

Shared libraries and dictionary that bdd-coder copies from deckrd (the original).

## Test target abbreviations

| Abbr   | Target                                   |
| ------ | ---------------------------------------- |
| `BSMT` | `make_spec_tmpdir` (bdd-coder helper)    |
| `SCL`  | Placement of the bdd-coder shared copies |
| `SCS`  | Startup of a standalone bdd-coder copy   |
| `SCT`  | `_compare_copy` of the spec              |

# 1. Each jar owns its lifecycle

## Status

Accepted on 2026-12-03.

## Context

An architecture review of pantry on 2026-12-03 found that eight jars repeat the same setup steps.
Each one validates its options, starts again from its defaults, calls `disable()` and then turns
itself back on. Each keeps an on flag, under the names `on`, `enabled` and `mode`. The review
proposed one shared lifecycle module. It would run those steps in order. Each jar would give it
only its defaults, a validator, an enable step and a disable step.

Three jars do not fit that shape:

- messages keeps its history across setups. `setup` records again without clearing the history.
  Only `disable` clears it. See `lua/pantry/messages/init.lua` and `stop` in
  `lua/pantry/messages/core/recorder.lua`.
- focus has a toggle. After setup it stays off unless `enabled = true`. The user turns it on and
  off with `enable`, `disable` and `toggle`. See `lua/pantry/focus/init.lua`.
- autosave has a mode: `on`, `off` or `auto`. The mode is also its on flag, and `toggle` returns
  to the mode from setup. See `lua/pantry/autosave/init.lua`.

## Decision

We keep one lifecycle per jar. We do not add a shared lifecycle module. It would need an option
for each of the three cases above. It would be as complex as the code it replaces.

## Consequences

The jars share a written contract instead. Every jar has `setup`, `disable` and `is_enabled`.
`docs/development.md`, section "Write a jar", states the rules. `lua/pantry/init.lua` drives every
jar through them. Each jar's end-to-end tests, under `tests/e2e/<jar>/`, check that it keeps the
rules. `tests/e2e/pantry/setup_spec.lua` and `tests/unit/pantry/setup_spec.lua` check how
`pantry.setup` calls the jars.

The setup steps stay repeated in each jar. Revisit this decision when most jars share one shape,
or when a jar breaks the contract in a way its tests did not catch.

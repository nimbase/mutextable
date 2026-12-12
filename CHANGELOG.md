# Changelog

## Unreleased
* `benchmarks/throughput.nim` plus a Benchmarks section in the README
  (lock overhead vs bare `Table`, thread scaling, snapshot cost).

## 0.1.0
* `MutexBox[T]` and `MutexBoxRef[T]` generic lock wrapper with
  `withLock`, `withValue`, `tryWithLock`, `getCopy`, `set`, `swap`.
* Table wrappers for all std variants (`Table`, `OrderedTable`,
  `TableRef`, `OrderedTableRef`, `CountTable`, `CountTableRef`)
  with per-op locking and snapshot `keys`, `values`, `pairs`.
* Atomic `getOrPut` and `hasKeyOrPut`, `pop` and `take` parity,
  `withTable` for every variant including count tables.
* Copying a box is a compile error. Moves and `ref` sharing supported.
* Threaded tests plus safety tests (KeyError recovery, nil inner
  tables, lock contention, mixed readers and writers).

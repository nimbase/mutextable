## Table specific mutex wrappers built on `mutextable/core`.
##
## Value tables use a copied snapshot policy for iteration:
## `keys`, `values` and `pairs` return a `seq` taken under a short lock.
## For a live view hold the lock yourself with `withTable`.
##
## Locking rules: one lock per table, and the lock is not reentrant.
## Do not nest table procs, `withTable`, `withLock`, or `withValue`
## on the same table. `getOrPut` and `hasKeyOrPut` exist so a
## check-then-insert stays atomic under a single acquisition.

import std/tables
import ./core

export tables
export core

type
  MutexTable*[K, V] = MutexBox[Table[K, V]]
  MutexOrderedTable*[K, V] = MutexBox[OrderedTable[K, V]]
  MutexTableRef*[K, V] = MutexBox[TableRef[K, V]]
  MutexOrderedTableRef*[K, V] = MutexBox[OrderedTableRef[K, V]]
  MutexCountTable*[A] = MutexBox[CountTable[A]]
  MutexCountTableRef*[A] = MutexBox[CountTableRef[A]]

# ----------------------------------------------------------------
# constructors (default size follows `tables.defaultInitialSize`)
# ----------------------------------------------------------------

proc initMutexTable*[K, V](initialSize: int = tables.defaultInitialSize): MutexTable[K, V] =
  initMutexBox[Table[K, V]](initTable[K, V](initialSize))

proc newMutexTable*[K, V](initialSize: int = tables.defaultInitialSize): ref MutexTable[K, V] =
  newMutexBox[Table[K, V]](initTable[K, V](initialSize))

proc initMutexOrderedTable*[K, V](initialSize: int = tables.defaultInitialSize): MutexOrderedTable[K, V] =
  initMutexBox[OrderedTable[K, V]](initOrderedTable[K, V](initialSize))

proc newMutexOrderedTable*[K, V](initialSize: int = tables.defaultInitialSize): ref MutexOrderedTable[K, V] =
  newMutexBox[OrderedTable[K, V]](initOrderedTable[K, V](initialSize))

proc initMutexTableRef*[K, V](initialSize: int = tables.defaultInitialSize): MutexTableRef[K, V] =
  initMutexBox[TableRef[K, V]](newTable[K, V](initialSize))

proc newMutexTableRef*[K, V](initialSize: int = tables.defaultInitialSize): ref MutexTableRef[K, V] =
  newMutexBox[TableRef[K, V]](newTable[K, V](initialSize))

proc initMutexOrderedTableRef*[K, V](initialSize: int = tables.defaultInitialSize): MutexOrderedTableRef[K, V] =
  initMutexBox[OrderedTableRef[K, V]](newOrderedTable[K, V](initialSize))

proc newMutexOrderedTableRef*[K, V](initialSize: int = tables.defaultInitialSize): ref MutexOrderedTableRef[K, V] =
  newMutexBox[OrderedTableRef[K, V]](newOrderedTable[K, V](initialSize))

proc initMutexCountTable*[A](initialSize: int = tables.defaultInitialSize): MutexCountTable[A] =
  initMutexBox[CountTable[A]](initCountTable[A](initialSize))

proc newMutexCountTable*[A](initialSize: int = tables.defaultInitialSize): ref MutexCountTable[A] =
  newMutexBox[CountTable[A]](initCountTable[A](initialSize))

proc initMutexCountTableRef*[A](initialSize: int = tables.defaultInitialSize): MutexCountTableRef[A] =
  initMutexBox[CountTableRef[A]](newCountTable[A](initialSize))

proc newMutexCountTableRef*[A](initialSize: int = tables.defaultInitialSize): ref MutexCountTableRef[A] =
  newMutexBox[CountTableRef[A]](newCountTable[A](initialSize))

# ----------------------------------------------------------------
# live access
# ----------------------------------------------------------------

template withTable*[K, V](m: var MutexTable[K, V], t: untyped, body: untyped): untyped =
  ## Holds the lock and exposes the inner `Table` as `ptr Table` named `t`.
  withValue(m, t, body)

template withTable*[K, V](m: ref MutexTable[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[K, V](m: var MutexOrderedTable[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[K, V](m: ref MutexOrderedTable[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[K, V](m: var MutexTableRef[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[K, V](m: ref MutexTableRef[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[K, V](m: var MutexOrderedTableRef[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[K, V](m: ref MutexOrderedTableRef[K, V], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[A](m: var MutexCountTable[A], t: untyped, body: untyped): untyped =
  ## Holds the lock and exposes the inner `CountTable` as `ptr` named `t`.
  withValue(m, t, body)

template withTable*[A](m: ref MutexCountTable[A], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[A](m: var MutexCountTableRef[A], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

template withTable*[A](m: ref MutexCountTableRef[A], t: untyped, body: untyped): untyped =
  withValue(m, t, body)

# ----------------------------------------------------------------
# value tables: Table and OrderedTable
# ----------------------------------------------------------------

proc `[]=`*[K, V](m: var MutexTable[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    p[][key] = val

proc `[]=`*[K, V](m: ref MutexTable[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    p[][key] = val

proc `[]=`*[K, V](m: var MutexOrderedTable[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    p[][key] = val

proc `[]=`*[K, V](m: ref MutexOrderedTable[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    p[][key] = val

proc `[]`*[K, V](m: var MutexTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = p[][key]

proc `[]`*[K, V](m: ref MutexTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = p[][key]

proc `[]`*[K, V](m: var MutexOrderedTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = p[][key]

proc `[]`*[K, V](m: ref MutexOrderedTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = p[][key]

proc getOrDefault*[K, V](m: var MutexTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: ref MutexTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: var MutexTable[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[K, V](m: ref MutexTable[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[K, V](m: var MutexOrderedTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: ref MutexOrderedTable[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: var MutexOrderedTable[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[K, V](m: ref MutexOrderedTable[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key, def)

proc getOrPut*[K, V](m: var MutexTable[K, V], key: K, val: V): V {.gcsafe.} =
  ## Copying variant of `mgetOrPut`. Returns a copy, never a live `var`.
  withValue(m, p):
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc getOrPut*[K, V](m: ref MutexTable[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc getOrPut*[K, V](m: var MutexOrderedTable[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc getOrPut*[K, V](m: ref MutexOrderedTable[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc hasKeyOrPut*[K, V](m: var MutexTable[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  ## The check and insert happen under one lock acquisition.
  withValue(m, p):
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKeyOrPut*[K, V](m: ref MutexTable[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKeyOrPut*[K, V](m: var MutexOrderedTable[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKeyOrPut*[K, V](m: ref MutexOrderedTable[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKey*[K, V](m: var MutexTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.hasKey(p[], key)

proc hasKey*[K, V](m: ref MutexTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.hasKey(p[], key)

proc hasKey*[K, V](m: var MutexOrderedTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.hasKey(p[], key)

proc hasKey*[K, V](m: ref MutexOrderedTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.hasKey(p[], key)

proc contains*[K, V](m: var MutexTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.contains(p[], key)

proc contains*[K, V](m: ref MutexTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.contains(p[], key)

proc contains*[K, V](m: var MutexOrderedTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.contains(p[], key)

proc contains*[K, V](m: ref MutexOrderedTable[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.contains(p[], key)

proc len*[K, V](m: var MutexTable[K, V]): int {.gcsafe.} =
  withValue(m, p):
    result = tables.len(p[])

proc len*[K, V](m: ref MutexTable[K, V]): int {.gcsafe.} =
  withValue(m, p):
    result = tables.len(p[])

proc len*[K, V](m: var MutexOrderedTable[K, V]): int {.gcsafe.} =
  withValue(m, p):
    result = tables.len(p[])

proc len*[K, V](m: ref MutexOrderedTable[K, V]): int {.gcsafe.} =
  withValue(m, p):
    result = tables.len(p[])

proc del*[K, V](m: var MutexTable[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    tables.del(p[], key)

proc del*[K, V](m: ref MutexTable[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    tables.del(p[], key)

proc del*[K, V](m: var MutexOrderedTable[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    tables.del(p[], key)

proc del*[K, V](m: ref MutexOrderedTable[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    tables.del(p[], key)

proc pop*[K, V](m: var MutexTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.pop(p[], key, val)

proc pop*[K, V](m: ref MutexTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.pop(p[], key, val)

proc pop*[K, V](m: var MutexOrderedTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.pop(p[], key, val)

proc pop*[K, V](m: ref MutexOrderedTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.pop(p[], key, val)

proc take*[K, V](m: var MutexTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.take(p[], key, val)

proc take*[K, V](m: ref MutexTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.take(p[], key, val)

proc take*[K, V](m: var MutexOrderedTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.take(p[], key, val)

proc take*[K, V](m: ref MutexOrderedTable[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.take(p[], key, val)

proc clear*[K, V](m: var MutexTable[K, V]) {.gcsafe.} =
  withValue(m, p):
    tables.clear(p[])

proc clear*[K, V](m: ref MutexTable[K, V]) {.gcsafe.} =
  withValue(m, p):
    tables.clear(p[])

proc clear*[K, V](m: var MutexOrderedTable[K, V]) {.gcsafe.} =
  withValue(m, p):
    tables.clear(p[])

proc clear*[K, V](m: ref MutexOrderedTable[K, V]) {.gcsafe.} =
  withValue(m, p):
    tables.clear(p[])

proc keys*[K, V](m: var MutexTable[K, V]): seq[K] {.gcsafe.} =
  ## Snapshot of keys taken under a short lock.
  withValue(m, p):
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[K, V](m: ref MutexTable[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[K, V](m: var MutexOrderedTable[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[K, V](m: ref MutexOrderedTable[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc values*[K, V](m: var MutexTable[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc values*[K, V](m: ref MutexTable[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc values*[K, V](m: var MutexOrderedTable[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc values*[K, V](m: ref MutexOrderedTable[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc pairs*[K, V](m: var MutexTable[K, V]): seq[(K, V)] {.gcsafe.} =
  ## Snapshot of pairs. Use `withTable` for a live consistent iteration.
  withValue(m, p):
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[K, V](m: ref MutexTable[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[K, V](m: var MutexOrderedTable[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[K, V](m: ref MutexOrderedTable[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

# ----------------------------------------------------------------
# ref tables (TableRef and OrderedTableRef, inner value is a ref)
# ----------------------------------------------------------------

template checkRefTable(p) =
  if p[] == nil:
    raise newException(Defect, "inner TableRef is nil")

proc `[]=`*[K, V](m: var MutexTableRef[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    p[][key] = val

proc `[]=`*[K, V](m: ref MutexTableRef[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    p[][key] = val

proc `[]=`*[K, V](m: var MutexOrderedTableRef[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    p[][key] = val

proc `[]=`*[K, V](m: ref MutexOrderedTableRef[K, V], key: K, val: sink V) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    p[][key] = val

proc `[]`*[K, V](m: var MutexTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = p[][key]

proc `[]`*[K, V](m: ref MutexTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = p[][key]

proc `[]`*[K, V](m: var MutexOrderedTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = p[][key]

proc `[]`*[K, V](m: ref MutexOrderedTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = p[][key]

proc getOrDefault*[K, V](m: var MutexTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: ref MutexTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: var MutexTableRef[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[K, V](m: ref MutexTableRef[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[K, V](m: var MutexOrderedTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: ref MutexOrderedTableRef[K, V], key: K): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key)

proc getOrDefault*[K, V](m: var MutexOrderedTableRef[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[K, V](m: ref MutexOrderedTableRef[K, V], key: K, def: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.getOrDefault(p[], key, def)

proc hasKey*[K, V](m: var MutexTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKey(p[], key)

proc hasKey*[K, V](m: ref MutexTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKey(p[], key)

proc hasKey*[K, V](m: var MutexOrderedTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKey(p[], key)

proc hasKey*[K, V](m: ref MutexOrderedTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKey(p[], key)

proc contains*[K, V](m: var MutexTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.contains(p[], key)

proc contains*[K, V](m: ref MutexTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.contains(p[], key)

proc contains*[K, V](m: var MutexOrderedTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.contains(p[], key)

proc contains*[K, V](m: ref MutexOrderedTableRef[K, V], key: K): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.contains(p[], key)

proc len*[K, V](m: var MutexTableRef[K, V]): int {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.len(p[])

proc len*[K, V](m: ref MutexTableRef[K, V]): int {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.len(p[])

proc len*[K, V](m: var MutexOrderedTableRef[K, V]): int {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.len(p[])

proc len*[K, V](m: ref MutexOrderedTableRef[K, V]): int {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.len(p[])

proc del*[K, V](m: var MutexTableRef[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.del(p[], key)

proc del*[K, V](m: ref MutexTableRef[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.del(p[], key)

proc del*[K, V](m: var MutexOrderedTableRef[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.del(p[], key)

proc del*[K, V](m: ref MutexOrderedTableRef[K, V], key: K) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.del(p[], key)

proc pop*[K, V](m: var MutexTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.pop(p[], key, val)

proc pop*[K, V](m: ref MutexTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.pop(p[], key, val)

proc pop*[K, V](m: var MutexOrderedTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.pop(p[], key, val)

proc pop*[K, V](m: ref MutexOrderedTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.pop(p[], key, val)

proc clear*[K, V](m: var MutexTableRef[K, V]) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.clear(p[])

proc clear*[K, V](m: ref MutexTableRef[K, V]) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.clear(p[])

proc clear*[K, V](m: var MutexOrderedTableRef[K, V]) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.clear(p[])

proc clear*[K, V](m: ref MutexOrderedTableRef[K, V]) {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    tables.clear(p[])

proc keys*[K, V](m: var MutexTableRef[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[K, V](m: ref MutexTableRef[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[K, V](m: var MutexOrderedTableRef[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[K, V](m: ref MutexOrderedTableRef[K, V]): seq[K] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc pairs*[K, V](m: var MutexTableRef[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[K, V](m: ref MutexTableRef[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[K, V](m: var MutexOrderedTableRef[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[K, V](m: ref MutexOrderedTableRef[K, V]): seq[(K, V)] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

# ----------------------------------------------------------------
# count tables
# ----------------------------------------------------------------

proc inc*[A](m: var MutexCountTable[A], key: A, val: int = 1) {.gcsafe.} =
  withValue(m, p):
    tables.inc(p[], key, val)

proc inc*[A](m: ref MutexCountTable[A], key: A, val: int = 1) {.gcsafe.} =
  withValue(m, p):
    tables.inc(p[], key, val)

proc inc*[A](m: var MutexCountTableRef[A], key: A, val: int = 1) {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      raise newException(Defect, "inner CountTableRef is nil")
    tables.inc(p[], key, val)

proc inc*[A](m: ref MutexCountTableRef[A], key: A, val: int = 1) {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      raise newException(Defect, "inner CountTableRef is nil")
    tables.inc(p[], key, val)

proc `[]`*[A](m: var MutexCountTable[A], key: A): int {.gcsafe.} =
  withValue(m, p):
    result = tables.`[]`(p[], key)

proc `[]`*[A](m: ref MutexCountTable[A], key: A): int {.gcsafe.} =
  withValue(m, p):
    result = tables.`[]`(p[], key)

proc `[]`*[A](m: var MutexCountTableRef[A], key: A): int {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      raise newException(Defect, "inner CountTableRef is nil")
    result = tables.`[]`(p[], key)

proc `[]`*[A](m: ref MutexCountTableRef[A], key: A): int {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      raise newException(Defect, "inner CountTableRef is nil")
    result = tables.`[]`(p[], key)

proc `[]=`*[A](m: var MutexCountTable[A], key: A, val: int) {.gcsafe.} =
  withValue(m, p):
    tables.`[]=`(p[], key, val)

proc `[]=`*[A](m: ref MutexCountTable[A], key: A, val: int) {.gcsafe.} =
  withValue(m, p):
    tables.`[]=`(p[], key, val)

proc getOrDefault*[A](m: var MutexCountTable[A], key: A, def: int = 0): int {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[A](m: ref MutexCountTable[A], key: A, def: int = 0): int {.gcsafe.} =
  withValue(m, p):
    result = tables.getOrDefault(p[], key, def)

proc hasKey*[A](m: var MutexCountTable[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.hasKey(p[], key)

proc hasKey*[A](m: ref MutexCountTable[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.hasKey(p[], key)

proc contains*[A](m: var MutexCountTable[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.contains(p[], key)

proc contains*[A](m: ref MutexCountTable[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    result = tables.contains(p[], key)

proc len*[A](m: var MutexCountTable[A]): int {.gcsafe.} =
  withValue(m, p):
    result = tables.len(p[])

proc len*[A](m: ref MutexCountTable[A]): int {.gcsafe.} =
  withValue(m, p):
    result = tables.len(p[])

proc len*[A](m: var MutexCountTableRef[A]): int {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      raise newException(Defect, "inner CountTableRef is nil")
    result = tables.len(p[])

proc len*[A](m: ref MutexCountTableRef[A]): int {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      raise newException(Defect, "inner CountTableRef is nil")
    result = tables.len(p[])

proc del*[A](m: var MutexCountTable[A], key: A) {.gcsafe.} =
  withValue(m, p):
    tables.del(p[], key)

proc del*[A](m: ref MutexCountTable[A], key: A) {.gcsafe.} =
  withValue(m, p):
    tables.del(p[], key)

proc pop*[A](m: var MutexCountTable[A], key: A, val: var int): bool {.gcsafe.} =
  ## Removes `key`, setting `val` to its count. Returns false when absent.
  withValue(m, p):
    result = tables.pop(p[], key, val)

proc pop*[A](m: ref MutexCountTable[A], key: A, val: var int): bool {.gcsafe.} =
  ## Removes `key`, setting `val` to its count. Returns false when absent.
  withValue(m, p):
    result = tables.pop(p[], key, val)

proc clear*[A](m: var MutexCountTable[A]) {.gcsafe.} =
  withValue(m, p):
    tables.clear(p[])

proc clear*[A](m: ref MutexCountTable[A]) {.gcsafe.} =
  withValue(m, p):
    tables.clear(p[])

proc keys*[A](m: var MutexCountTable[A]): seq[A] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[A](m: ref MutexCountTable[A]): seq[A] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

# ----------------------------------------------------------------
# symmetric extras: values/getOrPut/take for ref tables, full CountTableRef ops
# ----------------------------------------------------------------

proc values*[K, V](m: var MutexTableRef[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc values*[K, V](m: ref MutexTableRef[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc values*[K, V](m: var MutexOrderedTableRef[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc values*[K, V](m: ref MutexOrderedTableRef[K, V]): seq[V] {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = @[]
    for v in tables.values(p[]):
      result.add(v)

proc getOrPut*[K, V](m: var MutexTableRef[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc getOrPut*[K, V](m: ref MutexTableRef[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc getOrPut*[K, V](m: var MutexOrderedTableRef[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc getOrPut*[K, V](m: ref MutexOrderedTableRef[K, V], key: K, val: V): V {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    if tables.hasKey(p[], key):
      result = p[][key]
    else:
      p[][key] = val
      result = val

proc hasKeyOrPut*[K, V](m: var MutexTableRef[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKeyOrPut*[K, V](m: ref MutexTableRef[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKeyOrPut*[K, V](m: var MutexOrderedTableRef[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKeyOrPut(p[], key, val)

proc hasKeyOrPut*[K, V](m: ref MutexOrderedTableRef[K, V], key: K, val: V): bool {.gcsafe.} =
  ## Returns true when `key` was already present, else inserts `val`.
  withValue(m, p):
    checkRefTable(p)
    result = tables.hasKeyOrPut(p[], key, val)

proc take*[K, V](m: var MutexTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.take(p[], key, val)

proc take*[K, V](m: ref MutexTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.take(p[], key, val)

proc take*[K, V](m: var MutexOrderedTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.take(p[], key, val)

proc take*[K, V](m: ref MutexOrderedTableRef[K, V], key: K, val: var V): bool {.gcsafe.} =
  withValue(m, p):
    checkRefTable(p)
    result = tables.take(p[], key, val)

template checkCountRef(p) =
  if p[] == nil:
    raise newException(Defect, "inner CountTableRef is nil")

proc `[]=`*[A](m: var MutexCountTableRef[A], key: A, val: int) {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    tables.`[]=`(p[], key, val)

proc `[]=`*[A](m: ref MutexCountTableRef[A], key: A, val: int) {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    tables.`[]=`(p[], key, val)

proc getOrDefault*[A](m: var MutexCountTableRef[A], key: A, def: int = 0): int {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = tables.getOrDefault(p[], key, def)

proc getOrDefault*[A](m: ref MutexCountTableRef[A], key: A, def: int = 0): int {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = tables.getOrDefault(p[], key, def)

proc hasKey*[A](m: var MutexCountTableRef[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = tables.hasKey(p[], key)

proc hasKey*[A](m: ref MutexCountTableRef[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = tables.hasKey(p[], key)

proc contains*[A](m: var MutexCountTableRef[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = tables.contains(p[], key)

proc contains*[A](m: ref MutexCountTableRef[A], key: A): bool {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = tables.contains(p[], key)

proc del*[A](m: var MutexCountTableRef[A], key: A) {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    tables.del(p[], key)

proc del*[A](m: ref MutexCountTableRef[A], key: A) {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    tables.del(p[], key)

proc pop*[A](m: var MutexCountTableRef[A], key: A, val: var int): bool {.gcsafe.} =
  ## Removes `key`, setting `val` to its count. Returns false when absent.
  withValue(m, p):
    checkCountRef(p)
    result = tables.pop(p[], key, val)

proc pop*[A](m: ref MutexCountTableRef[A], key: A, val: var int): bool {.gcsafe.} =
  ## Removes `key`, setting `val` to its count. Returns false when absent.
  withValue(m, p):
    checkCountRef(p)
    result = tables.pop(p[], key, val)

proc clear*[A](m: var MutexCountTableRef[A]) {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    tables.clear(p[])

proc clear*[A](m: ref MutexCountTableRef[A]) {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    tables.clear(p[])

proc keys*[A](m: var MutexCountTableRef[A]): seq[A] {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc keys*[A](m: ref MutexCountTableRef[A]): seq[A] {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = @[]
    for k in tables.keys(p[]):
      result.add(k)

proc pairs*[A](m: var MutexCountTable[A]): seq[(A, int)] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[A](m: ref MutexCountTable[A]): seq[(A, int)] {.gcsafe.} =
  withValue(m, p):
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[A](m: var MutexCountTableRef[A]): seq[(A, int)] {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

proc pairs*[A](m: ref MutexCountTableRef[A]): seq[(A, int)] {.gcsafe.} =
  withValue(m, p):
    checkCountRef(p)
    result = @[]
    for k, v in tables.pairs(p[]):
      result.add((k, v))

# ----------------------------------------------------------------
# stringify (these beat generic object printing, which cannot
# handle the OS lock value; they never touch it)
# ----------------------------------------------------------------

proc `$`*[K, V](m: var MutexTable[K, V]): string {.gcsafe.} =
  withValue(m, p):
    result = $p[]

proc `$`*[K, V](m: ref MutexTable[K, V]): string {.gcsafe.} =
  withValue(m, p):
    result = $p[]

proc `$`*[K, V](m: var MutexOrderedTable[K, V]): string {.gcsafe.} =
  withValue(m, p):
    result = $p[]

proc `$`*[K, V](m: ref MutexOrderedTable[K, V]): string {.gcsafe.} =
  withValue(m, p):
    result = $p[]

proc `$`*[K, V](m: var MutexTableRef[K, V]): string {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      result = "nil"
    else:
      result = $p[]

proc `$`*[K, V](m: ref MutexTableRef[K, V]): string {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      result = "nil"
    else:
      result = $p[]

proc `$`*[K, V](m: var MutexOrderedTableRef[K, V]): string {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      result = "nil"
    else:
      result = $p[]

proc `$`*[K, V](m: ref MutexOrderedTableRef[K, V]): string {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      result = "nil"
    else:
      result = $p[]

proc `$`*[A](m: var MutexCountTable[A]): string {.gcsafe.} =
  withValue(m, p):
    result = $p[]

proc `$`*[A](m: ref MutexCountTable[A]): string {.gcsafe.} =
  withValue(m, p):
    result = $p[]

proc `$`*[A](m: var MutexCountTableRef[A]): string {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      result = "nil"
    else:
      result = $p[]

proc `$`*[A](m: ref MutexCountTableRef[A]): string {.gcsafe.} =
  withValue(m, p):
    if p[] == nil:
      result = "nil"
    else:
      result = $p[]

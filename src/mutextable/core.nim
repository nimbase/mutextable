## Core generic mutex wrapper.
##
## `MutexBox[T]` stores a value of any type `T` behind a lock.
## Use `withLock` or `withValue` to access it safely from multiple threads.
## Table specific helpers live in `mutextable/tableapi`.
##
## Locking rules: one lock per box, and the lock is not reentrant.
## Do not nest `withLock`, `withValue`, `tryWithLock`, or `withTable`
## on the same box. Nesting behavior differs by platform (Windows
## locks may tolerate it); never rely on it. Snapshots (`keys`, `values`, `pairs`) copy under a
## short lock instead of holding it while you iterate.

when not compileOption("threads"):
  {.error: "mutextable requires --threads:on.".}

import std/locks
import std/typetraits

type
  MutexBox*[T] = object
    lock: Lock
    data: T
    initialized: bool

  MutexBoxRef*[T] = ref MutexBox[T]

proc isInitialized*[T](m: var MutexBox[T]): bool {.inline.} =
  ## Returns true when the box holds a live lock.
  ## This reads the flag without locking, so only call it when no other
  ## thread can be initializing or deinitializing the box.
  result = m.initialized

proc isInitialized*[T](m: MutexBoxRef[T]): bool {.inline.} =
  ## Returns true when the ref box holds a live lock.
  result = m != nil and m.initialized

template checkInit(m: typed) =
  if not m.initialized:
    raise newException(Defect, "MutexBox used before init or after deinit")

proc initMutexBox*[T](val: sink T): MutexBox[T] =
  ## Creates an initialized box by moving `val` into it.
  initLock(result.lock)
  result.initialized = true
  result.data = val

proc initMutexBox*[T](): MutexBox[T] =
  ## Creates an initialized box holding `default(T)`.
  ## For tables prefer passing `initTable()` explicitly.
  initLock(result.lock)
  result.initialized = true

proc newMutexBox*[T](val: sink T): MutexBoxRef[T] =
  ## Heap allocated box, shareable across threads via the ref.
  ## Keep a reference alive until all threads joined.
  result = MutexBoxRef[T]()
  initLock(result.lock)
  result.initialized = true
  result.data = val

proc newMutexBox*[T](): MutexBoxRef[T] =
  ## Heap allocated box holding `default(T)`.
  result = MutexBoxRef[T]()
  initLock(result.lock)
  result.initialized = true

proc deinitMutexBox*[T](m: var MutexBox[T]) {.inline.} =
  ## Releases the OS lock. The box must not be used afterwards
  ## unless re-initialized. Safe to call twice.
  if m.initialized:
    deinitLock(m.lock)
    m.initialized = false

proc deinitMutexBox*[T](m: MutexBoxRef[T]) {.inline.} =
  ## Releases the OS lock held by a heap box.
  if m != nil and m.initialized:
    deinitLock(m.lock)
    m.initialized = false

proc `=destroy`[T](m: var MutexBox[T]) =
  if m.initialized:
    deinitLock(m.lock)
    m.initialized = false
  `=destroy`(m.data)

proc `=wasMoved`[T](m: var MutexBox[T]) =
  `=wasMoved`(m.data)
  m.initialized = false

proc `=copy`[T](dst: var MutexBox[T], src: MutexBox[T]) {.error: "MutexBox cannot be copied; share via ref, ptr or withValue".} =
  discard

proc `=dup`[T](src: MutexBox[T]): MutexBox[T] {.error: "MutexBox cannot be copied; share via ref, ptr or withValue".} =
  discard

proc `=trace`[T](m: var MutexBox[T], env: pointer) =
  `=trace`(m.data, env)

template withLock*[T](m: var MutexBox[T], body: untyped): untyped =
  ## Acquires the box lock for the duration of `body`.
  ## Access the payload via `withValue` or raw `addr` patterns instead.
  ## The lock is not reentrant: do not nest this on the same box.
  checkInit(m)
  acquire(m.lock)
  try:
    body
  finally:
    release(m.lock)

template withLock*[T](m: MutexBoxRef[T], body: untyped): untyped =
  ## Ref overload. The ref must be non-nil and initialized.
  if m == nil:
    raise newException(Defect, "MutexBoxRef is nil")
  checkInit(m[])
  acquire(m.lock)
  try:
    body
  finally:
    release(m.lock)

template withValue*[T](m: var MutexBox[T], v: untyped, body: untyped): untyped =
  ## Holds the lock and exposes the payload as `ptr T` named `v`.
  ## Use `v[]` to read or mutate. The pointer is only valid inside `body`.
  ## The lock is not reentrant: do not nest this on the same box.
  checkInit(m)
  acquire(m.lock)
  try:
    var v {.inject.} = addr m.data
    body
  finally:
    release(m.lock)

template withValue*[T](m: MutexBoxRef[T], v: untyped, body: untyped): untyped =
  ## Ref overload exposing the payload as `ptr T` named `v`.
  if m == nil:
    raise newException(Defect, "MutexBoxRef is nil")
  checkInit(m[])
  acquire(m.lock)
  try:
    var v {.inject.} = addr m.data
    body
  finally:
    release(m.lock)

template tryWithLock*[T](m: var MutexBox[T], body: untyped): bool =
  ## Runs `body` only when the lock is free. Returns acquisition status.
  checkInit(m)
  var acquired {.gensym.} = tryAcquire(m.lock)
  if acquired:
    try:
      body
    finally:
      release(m.lock)
  acquired

template tryWithLock*[T](m: MutexBoxRef[T], body: untyped): bool =
  ## Ref overload of `tryWithLock`.
  if m == nil:
    raise newException(Defect, "MutexBoxRef is nil")
  checkInit(m[])
  var acquired {.gensym.} = tryAcquire(m.lock)
  if acquired:
    try:
      body
    finally:
      release(m.lock)
  acquired

proc getCopy*[T](m: var MutexBox[T]): T {.gcsafe.} =
  ## Returns a copy of the payload taken under the lock.
  withValue(m, p):
    result = p[]

proc getCopy*[T](m: MutexBoxRef[T]): T {.gcsafe.} =
  ## Ref overload of `getCopy`.
  withValue(m, p):
    result = p[]

proc set*[T](m: var MutexBox[T], val: sink T) {.gcsafe.} =
  ## Replaces the payload under the lock.
  withValue(m, p):
    p[] = val

proc set*[T](m: MutexBoxRef[T], val: sink T) {.gcsafe.} =
  ## Ref overload of `set`.
  withValue(m, p):
    p[] = val

proc swap*[T](m: var MutexBox[T], val: var T) {.gcsafe.} =
  ## Swaps the payload with `val` under the lock.
  withValue(m, p):
    swap(p[], val)

proc swap*[T](m: MutexBoxRef[T], val: var T) {.gcsafe.} =
  ## Ref overload of `swap`.
  withValue(m, p):
    swap(p[], val)

# ----------------------------------------------------------------
# diagnostics
# ----------------------------------------------------------------

proc `$`*[T](m: var MutexBox[T]): string {.gcsafe.} =
  ## Short summary for logs and test failure messages.
  ## Holds the lock briefly and never touches the OS lock value,
  ## so generic object printing cannot recurse into it.
  ## Do not call this while already holding this box's lock.
  withLock(m):
    result = "MutexBox[" & name(T) & "]"

proc `$`*[T](m: MutexBoxRef[T]): string {.gcsafe.} =
  ## Ref overload. Renders `MutexBox[nil]` for a nil ref.
  if m == nil:
    return "MutexBox[nil]"
  withLock(m):
    result = "MutexBox[" & name(T) & "]"

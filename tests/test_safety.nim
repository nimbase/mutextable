import std/unittest
import std/typedthreads
import mutextable

var gStress: MutexTable[int, int]

proc stressWriter(id: int) {.thread.} =
  {.cast(gcsafe).}:
    for i in 0 ..< 200:
      gStress[id * 200 + i] = i

proc stressReader() {.thread.} =
  {.cast(gcsafe).}:
    for _ in 0 ..< 200:
      discard gStress.len
      discard gStress.keys()

suite "safety and edge cases":
  test "ownership moves, copies do not compile":
    # Note: implicit copies such as `var b = a` or `b = a` are rejected
    # by the compiler (`=copy` is not available for `MutexBox`).
    # That rejection happens after semantic analysis, so it cannot be
    # observed with `compiles()`; it was verified manually instead.
    # The supported transfer is an explicit move:
    var a = initMutexBox(41)
    var b = move(a)
    check b.getCopy() == 41
    b.deinitMutexBox()
    a.deinitMutexBox()

  test "lock releases after KeyError":
    var m = initMutexTable[int, int]()
    m[1] = 10
    expect KeyError:
      discard m[999]
    check m.len == 1
    m[2] = 20
    check m.len == 2
    check m[2] == 20
    m.deinitMutexBox()

  test "nil inner table raises Defect":
    var m = initMutexBox[TableRef[int, int]](nil)
    expect Defect:
      m[1] = 2
    expect Defect:
      discard m.len
    expect Defect:
      discard m.hasKey(1)
    m.deinitMutexBox()

  test "tryWithLock reports contention without blocking":
    var b = initMutexBox(0)
    var ran = false
    withLock(b):
      let got = tryWithLock(b):
        ran = true
      check not got
    check not ran
    let got2 = tryWithLock(b):
      ran = true
    check got2
    check ran
    b.deinitMutexBox()

  test "hasKeyOrPut inserts atomically":
    var m = initMutexTable[int, string]()
    check m.hasKeyOrPut(1, "one") == false
    check m.hasKeyOrPut(1, "uno") == true
    check m[1] == "one"
    check m.len == 1
    var o = initMutexOrderedTable[int, int]()
    check o.hasKeyOrPut(7, 70) == false
    check o.hasKeyOrPut(7, 71) == true
    check o[7] == 70
    var r = initMutexTableRef[int, int]()
    check r.hasKeyOrPut(3, 30) == false
    check r.hasKeyOrPut(3, 31) == true
    check r[3] == 30
    m.deinitMutexBox()
    o.deinitMutexBox()
    r.deinitMutexBox()

  test "count pop and count withTable":
    var c = initMutexCountTable[string]()
    c.inc("a", 3)
    var n = 0
    check c.pop("a", n)
    check n == 3
    check not c.pop("missing", n)
    withTable(c, t):
      tables.inc(t[], "b")
    check c["b"] == 1
    check c.pairs().len == 1
    var cr = initMutexCountTableRef[string]()
    cr.inc("x", 2)
    var m2 = 0
    check cr.pop("x", m2)
    check m2 == 2
    withTable(cr, t):
      tables.inc(t[], "y")
    check cr["y"] == 1
    c.deinitMutexBox()
    cr.deinitMutexBox()

  test "mixed readers and writers":
    gStress = initMutexTable[int, int]()
    const W = 4
    const R = 2
    var writers: array[W, Thread[int]]
    var readers: array[R, Thread[void]]
    for i in 0 ..< W:
      createThread(writers[i], stressWriter, i)
    for i in 0 ..< R:
      createThread(readers[i], stressReader)
    for i in 0 ..< W:
      joinThread(writers[i])
    for i in 0 ..< R:
      joinThread(readers[i])
    check gStress.len == W * 200
    gStress.deinitMutexBox()

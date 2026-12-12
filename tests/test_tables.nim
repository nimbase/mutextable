import std/unittest
import std/typedthreads
import mutextable

var gTable: MutexTable[int, int]
var gOrdered: MutexOrderedTable[int, int]
var gTableRef: MutexTableRef[int, int]
var gCount: MutexCountTable[string]

proc workerTable(id: int) {.thread.} =
  {.cast(gcsafe).}:
    for i in 0 ..< 500:
      let k = id * 500 + i
      gTable[k] = k * 2

proc workerOrdered(id: int) {.thread.} =
  {.cast(gcsafe).}:
    for i in 0 ..< 500:
      let k = id * 500 + i
      gOrdered[k] = k + 1

proc workerTableRef(id: int) {.thread.} =
  {.cast(gcsafe).}:
    for i in 0 ..< 500:
      let k = id * 500 + i
      gTableRef[k] = k * 3

proc workerCount() {.thread.} =
  {.cast(gcsafe).}:
    for _ in 0 ..< 1000:
      gCount.inc("hits")

suite "MutexTable variants":
  test "basic Table ops":
    var m = initMutexTable[int, string]()
    m[1] = "one"
    m[2] = "two"
    check m[1] == "one"
    check m.hasKey(2)
    check 1 in m
    check m.len == 2
    check m.getOrDefault(9) == ""
    check m.getOrDefault(9, "d") == "d"
    check m.getOrPut(3, "three") == "three"
    check m.len == 3
    var v = ""
    check m.pop(2, v)
    check v == "two"
    check m.len == 2
    m.del(1)
    check m.len == 1
    m.clear()
    check m.len == 0
    m.deinitMutexBox()

  test "threads fill MutexTable":
    gTable = initMutexTable[int, int]()
    const N = 4
    var thrs: array[N, Thread[int]]
    for i in 0 ..< N:
      createThread(thrs[i], workerTable, i)
    for i in 0 ..< N:
      joinThread(thrs[i])
    check gTable.len == N * 500
    check gTable[0] == 0
    check gTable[1999] == 3998
    gTable.deinitMutexBox()

  test "threads fill MutexOrderedTable":
    gOrdered = initMutexOrderedTable[int, int]()
    const N = 4
    var thrs: array[N, Thread[int]]
    for i in 0 ..< N:
      createThread(thrs[i], workerOrdered, i)
    for i in 0 ..< N:
      joinThread(thrs[i])
    check gOrdered.len == N * 500
    gOrdered.deinitMutexBox()

  test "threads fill MutexTableRef":
    gTableRef = initMutexTableRef[int, int]()
    const N = 4
    var thrs: array[N, Thread[int]]
    for i in 0 ..< N:
      createThread(thrs[i], workerTableRef, i)
    for i in 0 ..< N:
      joinThread(thrs[i])
    check gTableRef.len == N * 500
    check gTableRef[7] == 21
    gTableRef.deinitMutexBox()

  test "threads inc MutexCountTable":
    gCount = initMutexCountTable[string]()
    const N = 4
    var thrs: array[N, Thread[void]]
    for i in 0 ..< N:
      createThread(thrs[i], workerCount)
    for i in 0 ..< N:
      joinThread(thrs[i])
    check gCount["hits"] == N * 1000
    check gCount.hasKey("hits")
    check gCount.len == 1
    gCount.deinitMutexBox()

  test "ordered ref and count ref basics":
    var o = initMutexOrderedTableRef[int, string]()
    o[1] = "a"
    check o[1] == "a"
    check o.len == 1
    o.deinitMutexBox()
    var c = initMutexCountTableRef[string]()
    c.inc("x")
    c.inc("x", 2)
    check c["x"] == 3
    check c.len == 1
    c.deinitMutexBox()

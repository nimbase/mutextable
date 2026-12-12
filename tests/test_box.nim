import std/unittest
import std/typedthreads
import mutextable

var gBox: MutexBox[int]
var gRefBox: MutexBoxRef[int]

proc workerIncrements() {.thread.} =
  for _ in 0 ..< 1000:
    {.cast(gcsafe).}:
      withValue(gBox, p):
        p[] += 1

proc workerRefIncrements() {.thread.} =
  for _ in 0 ..< 1000:
    {.cast(gcsafe).}:
      withValue(gRefBox, p):
        p[] += 1

suite "MutexBox generic":
  test "init/get/set":
    var b = initMutexBox(41)
    check b.getCopy() == 41
    b.set(42)
    check b.getCopy() == 42
    withValue(b, p):
      p[] += 1
    check b.getCopy() == 43
    var other = 100
    b.swap(other)
    check b.getCopy() == 100
    check other == 43
    b.deinitMutexBox()

  test "new ref box":
    var r = newMutexBox[string]("hi")
    check r.getCopy() == "hi"
    r.set("yo")
    check r.getCopy() == "yo"
    r.deinitMutexBox()

  test "withLock and tryWithLock":
    var b = initMutexBox(0)
    withLock(b):
      discard
    let got = tryWithLock(b):
      discard
    check got
    b.deinitMutexBox()

  test "threads increment value box":
    gBox = initMutexBox(0)
    const N = 4
    var thrs: array[N, Thread[void]]
    for i in 0 ..< N:
      createThread(thrs[i], workerIncrements)
    for i in 0 ..< N:
      joinThread(thrs[i])
    check gBox.getCopy() == N * 1000
    gBox.deinitMutexBox()

  test "threads increment ref box":
    gRefBox = newMutexBox(0)
    const N = 4
    var thrs: array[N, Thread[void]]
    for i in 0 ..< N:
      createThread(thrs[i], workerRefIncrements)
    for i in 0 ..< N:
      joinThread(thrs[i])
    check gRefBox.getCopy() == N * 1000
    gRefBox.deinitMutexBox()

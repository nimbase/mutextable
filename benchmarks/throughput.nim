## Throughput and scaling numbers for `MutexBox` / `MutexTable`.
##
## Build: `nim c -r --threads:on --mm:atomicArc -d:release
##   benchmarks/throughput.nim`

import std/[monotimes, times, tables, typedthreads]
import mutextable

const Ops = 1_000_000

proc report(name: string, ops: int, us: int64) =
  echo name, " ops=", ops, " total=", us, "us us/op=",
    us.float64 / ops.float64, " ops/s=", (ops.float64 / us.float64 * 1e6).int

template timeIt(name: string, ops: int, body: untyped) =
  block:
    body # warmup
    let t0 = getMonoTime()
    body
    report(name, ops, (getMonoTime() - t0).inMicroseconds)

# 1. Bare Table baseline vs MutexTable, single thread.
var bare = initTable[int, int](Ops)
timeIt("bare Table[]=", Ops):
  for i in 0 ..< Ops:
    bare[i] = i

var mtab = initMutexTable[int, int](Ops)
timeIt("MutexTable[]=", Ops):
  for i in 0 ..< Ops:
    mtab[i] = i

var sumBare = 0
timeIt("bare Table[]", Ops):
  sumBare = 0
  for i in 0 ..< Ops:
    sumBare += bare[i]

var sumLocked = 0
timeIt("MutexTable[]", Ops):
  sumLocked = 0
  for i in 0 ..< Ops:
    sumLocked += mtab[i]
doAssert sumBare == sumLocked

# 2. MutexBox increment: one acquire per op vs one acquire total.
var box = initMutexBox(0)
timeIt("MutexBox incr (per-op lock)", Ops):
  withValue(box, p):
    p[] = 0
  for _ in 0 ..< Ops:
    withValue(box, p):
      p[] += 1

timeIt("MutexBox incr (held lock)", Ops):
  withValue(box, p):
    p[] = 0
    for _ in 0 ..< Ops:
      p[] += 1

# 3. Shared-counter scaling: fixed 1M increments, more threads.
var gCounter: MutexBox[int]

proc incWorker(n: int) {.thread.} =
  {.cast(gcsafe).}:
    for _ in 0 ..< n:
      withValue(gCounter, p):
        p[] += 1

for workers in [1, 2, 4, 8]:
  gCounter = initMutexBox(0)
  let perThread = Ops div workers
  var thrs = newSeq[Thread[int]](workers)
  let t0 = getMonoTime()
  for i in 0 ..< workers:
    createThread(thrs[i], incWorker, perThread)
  joinThreads(thrs)
  let us = (getMonoTime() - t0).inMicroseconds
  doAssert gCounter.getCopy() == perThread * workers
  report("incr threads=" & $workers, perThread * workers, us)
  gCounter.deinitMutexBox()

# 4. Disjoint table fill: fixed 400k inserts across workers.
const FillOps = 400_000
var gFill: MutexTable[int, int]
var gChunk: int

proc fillWorker(id: int) {.thread.} =
  {.cast(gcsafe).}:
    for i in 0 ..< gChunk:
      let k = id * gChunk + i
      gFill[k] = k

for workers in [1, 2, 4]:
  gChunk = FillOps div workers
  gFill = initMutexTable[int, int](FillOps)
  var thrs = newSeq[Thread[int]](workers)
  let t0 = getMonoTime()
  for i in 0 ..< workers:
    createThread(thrs[i], fillWorker, i)
  joinThreads(thrs)
  let us = (getMonoTime() - t0).inMicroseconds
  echo "fill threads=", workers, " len=", gFill.len, " total=", us, "us"
  gFill.deinitMutexBox()

# 5. Snapshot cost on a 100k table.
var big = initMutexTable[int, int](100_000)
for i in 0 ..< 100_000:
  big[i] = i
timeIt("keys() snapshot 100k", 10):
  for _ in 0 ..< 10:
    discard big.keys()
timeIt("pairs() snapshot 100k", 10):
  for _ in 0 ..< 10:
    discard big.pairs()
big.deinitMutexBox()
mtab.deinitMutexBox()
box.deinitMutexBox()

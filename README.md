<p align="center">
  Thread-safe boxes and tables for Nim, guarded by locks<br>
</p>

<p align="center">
  <code>nimble install mutextable</code>
</p>

<p align="center">
  <a href="https://nimbase.github.io/mutextable/">API reference</a><br>
  <img src="https://github.com/nimbase/mutextable/workflows/test/badge.svg" alt="Github Actions">  <img src="https://github.com/nimbase/mutextable/workflows/docs/badge.svg" alt="Github Actions">
</p>


## Features
* `MutexBox[T]` wraps any value behind a lock, plus `MutexBoxRef[T]` for heap sharing across threads.
* Table wrappers for every std variant: `MutexTable`, `MutexOrderedTable`, `MutexTableRef`, `MutexOrderedTableRef`, `MutexCountTable`, `MutexCountTableRef`.
* Short-lock ops (`[]=`, `[]`, `getOrDefault`, `getOrPut`, `hasKeyOrPut`, `del`, `pop`, `take`, `clear`, `inc`) plus snapshot iteration (`keys`, `values`, `pairs` return copies).
* `withValue` and `withTable` templates for live access under one held lock, and `tryWithLock` for non-blocking attempts.
* Copying a box is a compile error. Ownership moves with `move`, or share via `ref`.
* Locks are not reentrant: never nest locking calls on the same box
  (Windows locks may appear to tolerate this; do not rely on it).

## Examples
```nim
import mutextable

var box = initMutexBox(0)
withValue(box, p):
  p[] += 1
echo box.getCopy()

var table = initMutexTable[int, string]()
table[1] = "one"
echo table[1]
echo table.keys()

withTable(table, t):
  for k, v in tables.pairs(t[]):
    echo k, v

box.deinitMutexBox()
table.deinitMutexBox()
```

```nim
import std/typedthreads
import mutextable

var g: MutexTable[int, int]
g = initMutexTable[int, int]()

proc worker(id: int) {.thread.} =
  {.cast(gcsafe).}:
    g[id] = id

var thrs: array[4, Thread[int]]
for i in 0 ..< 4:
  createThread(thrs[i], worker, i)
joinThreads(thrs)
g.deinitMutexBox()
```

Requires `--threads:on`. For payloads holding `string`, `seq`, or `ref`
shared across threads, build with `--mm:atomicArc`.

## Benchmarks
`benchmarks/throughput.nim` measures lock overhead against a bare
`Table`, plus scaling under contention (12-core macOS, `-d:release`,
`--mm:atomicArc`, 1M ops unless noted):

| Workload | Result |
|---|---|
| bare `Table[]=` | 0.040 us/op (24.9M ops/s) |
| `MutexTable[]=` | 0.058 us/op (17.3M ops/s) |
| bare `Table[]` | 0.034 us/op (29.7M ops/s) |
| `MutexTable[]` | 0.056 us/op (17.8M ops/s) |
| `MutexBox` incr, per-op lock | 0.0056 us/op (179M ops/s) |
| `MutexBox` incr, held lock | 0.0005 us/op |
| shared incr, 1 / 2 / 4 / 8 threads | 5.5 / 12.0 / 14.5 / 20.9 ms total |
| disjoint fill 400k, 1 / 2 / 4 threads | 21.6 / 46.4 / 52.2 ms total |
| `keys()` snapshot, 100k table | 1.13 ms per snapshot |
| `pairs()` snapshot, 100k table | 1.24 ms per snapshot |

Takeaways: an uncontended lock costs about 6ns, table ops pay roughly
1.4x over a bare `Table`, and a shared counter or table stops scaling
past 1-2 threads because every op serializes. Batch work inside one
`withValue` or `withTable` block when that matters.

Run it with: `nim c -r --threads:on --mm:atomicArc -d:release benchmarks/throughput.nim`

### ❤ Contributions & Support
- 🐛 Found a bug? [Create a new Issue](https://github.com/nimbase/mutextable/issues)
- 👋 Wanna help? [Fork it!](https://github.com/nimbase/mutextable/fork)

### 🎩 License
MIT license | Nim Community.

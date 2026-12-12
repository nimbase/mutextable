import std/unittest
import std/algorithm
import mutextable

suite "snapshot vs live iteration":
  test "snapshot keys/values/pairs are copies":
    var m = initMutexTable[int, int]()
    for i in 0 ..< 5:
      m[i] = i * 10
    let ks = m.keys()
    let vs = m.values()
    let ps = m.pairs()
    check ks.len == 5
    check vs.len == 5
    check ps.len == 5
    var mutKs = ks
    mutKs.add(999)
    check m.len == 5
    check not m.hasKey(999)
    var total = 0
    for (k, v) in ps:
      total += v
    check total == 100
    m.deinitMutexBox()

  test "withTable gives live consistent view":
    var m = initMutexTable[int, int]()
    for i in 0 ..< 4:
      m[i] = i
    withTable(m, t):
      var seen: seq[int] = @[]
      for k, v in tables.pairs(t[]):
        seen.add(k)
        check v == k
      check seen.len == 4
      t[][100] = 100
    check m.hasKey(100)
    check m.len == 5
    m.deinitMutexBox()

  test "live iteration sees consistent shape via withTable":
    var m = initMutexOrderedTable[int, int]()
    for i in 0 ..< 3:
      m[i] = i
    withTable(m, t):
      var count = 0
      for k in tables.keys(t[]):
        count += 1
        discard k
      check count == 3
    let snap = m.keys()
    check snap.sorted() == @[0, 1, 2]
    m.deinitMutexBox()

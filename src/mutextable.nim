## Mutex protected boxes and tables.
##
## `MutexBox[T]` wraps any type behind a lock.
## `MutexTable[K, V]` and friends wrap the std table variants.
## Iteration uses snapshots by default, see `withTable` for live access.

import ./mutextable/core
import ./mutextable/tableapi

export core
export tableapi

# Puma's clustered shutdown with Solid Queue

The production [Commitkin check](https://github.com/commitkin/demo-puma/pull/1/checks?check_run_id=150430147800) failed on the current head of the [demo PR](https://github.com/commitkin/demo-puma/pull/1). The real Puma gem built from the parent of upstream #4001 passed. The gem built from the proposed merge reproduced the same shutdown failure twice. Commitkin recorded `regression / candidate_failed`.

| Linux AMD64 attempt | Time after acknowledged stop | Master, shutdown hook and queue |
|---|---:|---|
| #4001 parent | 0.337s | Exit 0, hook ran, no live processes |
| #4001 merged change | 10.048s | Master, queue supervisor, dispatcher and queue worker alive, hook absent |
| Same candidate, fresh attempt | 10.050s | Same processes alive, hook absent |
| #4135 merged fix, independent control | 0.371s | Exit 0, hook ran, no live processes |

Each run observed the requested job's ID and its worker PID before stopping Puma. Each failed run completed its own cleanup. [Signed-out test output](production.log) · [Downstream Actions job](https://github.com/commitkin/demo-rails-solid-queue/actions/runs/48912201431/job/150430162403) · [Signed-out control output](control.log) · [Fixed control Actions job](https://github.com/commitkin/demo-rails-solid-queue/actions/runs/48911955408/job/150429339691)

## What was tested

The producer snapshots match all 341 upstream tracked files outside `.github/` by path, mode and Git blob. The demo PR diff matches the complete upstream three-file patch byte for byte. Both revisions identify themselves as version 8.0.2. Commitkin installed the built gem from each revision. The digest of all 96 installed packaged files matched the corresponding original upstream build for each arm. The two candidate archives and their installed archive hashes matched each other, and all three production attempts reported the same fingerprint for every other dependency. Archive hashes and file-content digests are in the logs and [local source matrix](local.md).

| Revision | Identity |
|---|---|
| Original parent | [9ca276fc](https://github.com/puma/puma/commit/9ca276fcce8a4e2eee523952debbdbd5f07feac1) |
| Original merged change | [aef89221](https://github.com/puma/puma/commit/aef89221e4d729c3133c723844382331ba3bbbd9) |
| Demo base / head / GitHub test merge | `d00ce26a1a552a70fc4cfe08f9dfa4bed8e295cb` / `a2cae9eef99e4002c0969b0e5e2cae9385a31aa9` / `0d0ede2a3dd8ed6d195799280e2a715da2c9d862` |
| Consumer for production and control | [38e6d943](https://github.com/commitkin/demo-rails-solid-queue/tree/38e6d94302c7b67dae52a162cda32611725b816b) |
| Merged fix | [f1b226c1](https://github.com/puma/puma/commit/f1b226c1e497c5a6b949eb73e2c365449c2ef6c9) |

The disposable Rails fixture has a checksummed dependency lock, Rails 8.1.4.1, Solid Queue 1.7.2, sqlite3 2.10.2, default fork mode and two Puma workers. It covers the normal control-socket stop. The original report used macOS and Ruby 4.0.7. The local matrix used macOS 27.2.1 on arm64 with Ruby 4.0.7. The production comparison and separate fixed control used Linux AMD64 and the same Ruby 4.0.7 Bookworm image pinned by digest. Platform-native dependencies differ between macOS and Linux. The historical reporter's full application and transitive lockfile were unavailable for this replay.

The release checks ran the original RubyGems source archives. Puma 8.0.3 and 8.1.1 exited cleanly and 8.1.0 hung. The immediate parent of the separate fix also hung. [Eight local attempts](local.md) · [Local output](macos.log) · [Reproduction instructions](reproduce.md) · [Upstream reproduction](https://github.com/puma/puma/issues/4133#issuecomment-6889299439)


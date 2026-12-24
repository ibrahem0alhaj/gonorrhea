# A · Online play & integration
- Task — A5 complete on codex/a5-host-performance, based on 8afb913.
- Harness — one host plus nine ENet clients in one headless process, UDP 17530–17539; 539 measured ticks per run. Host simulation timings exclude ENet poll and rendering.
- Fix — scheduled motion follows its own cadence; ordinary hits no longer send full snapshots. Reliable cues, KOs and lifecycle commits remain.
- Impaired before → after — 120–140 ms nominal RTT and 5% deterministic datagram drops; downstream 31.3–33.3 → 25.4–25.6 kB/s per client; sample gap p95 150 → 100 ms, max 250 → 100 ms.
- Host work p95 1.31 → 1.38 ms impaired; largest UDP payload 1392 → 1231 B. All ten dash cues matched per peer. A3 delayed movement smoke passed on 17545/17546.
- Limits — headless scripted load with visual cue playback suppressed; no WAN, human stutter, or RTX 3060 validation. One clean-run client still saw a 1.6 s accepted-sample gap. Investigate across separate processes before using it as release evidence.
- Next — review the benchmark results and retest that outlier with real clients.

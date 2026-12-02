# WhenAndWhere GUI qualification

Current production candidate: `9007f4a27903178b996f45dbbf90b1cd5f4acf3e`.

Latest: [one-line clock/PST/lock adjustment](validation/time-status-inline-20261201/RESULTS.md), deployed to HUB-5 with fresh screenshots.

See the [2026-12-01 native validation and HUB-5 deployment report](validation/whenandwhere-20261201/RESULTS.md) for current behavior, results, fresh screenshots, limitations and rollback. This documentation/tests/images branch is separate from upstream PR #3032.

The Time dialog is now static, two-column and fixed-position. Older automatic-refresh and three-column screenshots are historical and remain only on the preserved older validation branch.

## Reproduce isolated source checks

```sh
python3 tests/gps-lock-run.py --ucode /path/to/ucode --ucode-library /path/to/modules --playwright-module /path/to/playwright-core
python3 tests/ntp-annotations.py
```

All clock/config/service writes are mocked; real socket cases use private loopback. Use target-firmware ucode for native qualification. `tests/live-http-replay.cjs` needs private, freshly captured native HTTP/CSS, so those captures are intentionally not in Git. Do not copy fixtures into live state caches or force clock/settings changes to produce screenshots.

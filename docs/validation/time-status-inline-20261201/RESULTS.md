# One-line clock, PST and lock state — 2026-12-01

## GUI adjustment

Production branch `feature/gps-time-status-ui`, HEAD **`9007f4a27903178b996f45dbbf90b1cd5f4acf3e`**. The clock value, uppercase timezone and primary status badge now share a single non-wrapping row, for example **11:20 pm PST [LOCKED · GPS]**. Previously PST and the primary badge were together below the time. Independent secondary GPS receiver status remains on its separate row for NTP or Local PC sources.

Only `health.ut` markup and one scoped `user.css` rule changed: **two files, +12/-6** relative to `9c3b8c1`. Badge colors, typography, padding, corners, hover content, Time dialog and native health refresh are unchanged. Clock/zone typography remains matched; 12/24-hour formatting expressions are unchanged. No new ARIA attributes, polling, receiver detection, dependencies or synchronization changes.

Upstream PR diff remains **ten production files, +839/-13** against `c3fb154b808b10a29962c41a77302116ffaae7eb`. Tests/reports/images stay on the separate fork validation branch. The identical production patch is carried there for source provenance.

## Checks run

| Scope | Passed |
|---|---:|
| HUB-5 installed-compatible native fixtures, including actual modified template | 511 |
| HUB-5 native compile/removal checks | 8 |
| Host actual-template checks, upstream / installed-compatible | 345 / 345 |
| Host compile/removal checks, each source variant | 8 |
| Browser status views, each source variant | 1,216 |
| Browser popup views, each source variant | 608 |
| Fresh actual-native-HTTP status/popup replay pairs | 16 |

Browser coverage is widths320/375/768/960 and all four themes; status covers authenticated/public views. Geometry checks verify that clock, timezone and primary badge share the same line without clipping. Existing badge appearance, native refresh, static popup, staged setting, Done/Cancel and reopen behavior pass; no page errors or removed-route requests. Fixture states are simulated. The actual native HTTP replay also checks the one-line geometry and uppercase PST with normal clock typography.

Current `health.ut` is identical in upstream and installed-compatible sources; the latter retains the exact installed legacy stylesheet plus only the scoped new rule. No current-main firmware-wide overlay was used. Existing native GPS/NTP source and manager files were hash-verified unchanged. [Full prior native/source qualification](../whenandwhere-20261201/RESULTS.md) remains the baseline for unchanged components.

## HUB-5 deployment

Verified MikroTik hAP ac3 / AREDN4.26.10.0 and pinned current boot. Backed up both live files, SHA-256, ownership and permissions; staged and natively validated the compatible candidate before atomic installation. Guarded rollback was verified in RAM. **Only uhttpd restarted**; GPSD/manager and native synchronization were not reloaded, and no clock-setting/config/radio commands were forced.

Both deployed hashes and metadata verified. All **32 config hashes**, boot/firmware, radio configuration and firewall structure were preserved across deployment. All eight other production targets remain byte-identical to the previous qualified deployment. [Before/after SHA-256 and metadata](source-hashes.json); [test/deployment summary](summary.json).

Rollback for this adjustment: `sh /tmp/time-status-inline-20261201/rollback.sh`. It verifies node/boot/firmware and source provenance, restores only these two originals with their modes/ownership, then restarts uhttpd. `--verify-only` checks without installing. This reverts to the previous qualified GUI; a later full-feature rollback should first undo this adjustment because the older guarded rollback expects the previous hashes. Local private backups remain available; node rollback files are RAM-only.

## Current screenshots

These are **fresh actual HUB-5 HTTP/CSS captures replayed offline**, not direct live-browser or simulated receiver captures. Raw authenticated HTTP/configs are private. All themes have desktop/mobile status images in [the image directory](../../images/time-status-inline-20261201).

| Desktop 960px | Mobile 375px |
|---|---|
| ![HUB-5 desktop one-line clock — native HTTP replay](../../images/time-status-inline-20261201/hub5-http-status-light-960.png) | ![HUB-5 mobile one-line clock — native HTTP replay](../../images/time-status-inline-20261201/hub5-http-status-light-375.png) |

The owner-requested placement change does not resolve the outstanding colored-badge versus colored-text design decision or documented contrast issues. The PR stays draft; no review threads resolved. No #3058 integration, new accuracy collector or physical fault/network/PC/reboot/PPS qualification was performed in this GUI-only adjustment.

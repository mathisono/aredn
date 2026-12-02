# Time-status review, contrast and hardware follow-up — 2026-12-02

## Candidate and scope

- Production: `feature/gps-time-status-ui`, commit **3603287bfed33db6e00b71351fd37739e38cfc3f**.
- Upstream baseline: `c3fb154b808b10a29962c41a77302116ffaae7eb`; **11 production files, +844/−13**. The added file relative to the previous 10-file candidate is the existing Color-blind theme stylesheet.
- This revision changes only three stylesheets: one time-only foreground variable, its Color-blind value, and a Time-diagnostics-only caption override. Generic firmware badge text and native neighbor captions are unaffected. Badge backgrounds, geometry, fonts and the one-line clock/uppercase timezone/status presentation are preserved.
- The PR remains draft. No numerical accuracy collector, PPS function, USB mechanism, package, clock command, source-selection or synchronization-cadence change was added. The earlier private 24-hour study is not included or restarted.

## Contrast — fixed

Computed sRGB text/background ratios from the actual native-rendered DOM, checked against **4.5:1** for every time/GPS badge state and diagnostic text:

| Theme | Lowest time/GPS badge ratio | Diagnostic caption ratio |
|---|---:|---:|
| Light | 5.20:1 | 9.10:1 |
| Dark | 8.01:1 | 16.70:1 |
| Color-blind | 5.64:1 | 21:1 |
| High-contrast | 5.20:1 | 21:1 |

The previous Color-blind badge (~2.7:1) and Light diagnostic-caption (~2.3:1) findings are addressed. This is a scoped text-contrast qualification, not a claim of full accessibility compliance. Other native controls/captions were not restyled.

## Current validation

| Scope | Observed result |
|---|---|
| Host native ucode, upstream source | 345 actual-template checks + 8 compile/removal checks passed |
| Host native ucode, installed-compatible source | 345 actual-template checks + 8 compile/removal checks passed |
| HUB-5 installed interpreter | 345 actual-template checks + 8 compile/removal checks passed |
| Upstream browser matrix | 1,216 status + 608 popup views passed |
| Installed-compatible browser matrix | 1,216 status + 608 popup views passed |
| Fresh actual-node HTTP/CSS replay | 16 status/popup pairs passed |
| Actual GPSD outage/recovery HTTP replay | 8 failure/recovery pairs passed; successful synchronization history preserved |

Matrices cover 38 states, 320/375/768/960 px and all four themes. Assertions include badge design, a single clock/timezone/primary-status line, independent GPS health, 12 fixed fields, text wrapping, no added ARIA/status roles, native health refresh, staged settings and Done/Cancel, and no automatic Time-popup refresh or obsolete route. No browser page errors or remaining tested contrast failures were observed.

The previous 511 native core fixture checks are documented in the [baseline qualification](../whenandwhere-20261201/RESULTS.md); they were not all rerun for these stylesheet-only changes. Native source modules/scripts are unchanged by this revision.

## Actual HUB-5 deployment and hardware tests

Target: **MikroTik hAP ac3, AREDN 4.26.10.0**, local receiver `/dev/ttyACM0`. The installed-source-compatible candidate was retained; upstream manager code was not copied blindly onto older firmware.

### Stylesheet deployment

Three fresh originals were backed up with SHA-256, ownership and permissions; the installed candidate compiled/rendered before installation. Provenance-guarded rollback passed `--verify-only`. Installation used atomic replacements and restarted **uhttpd only**. All **32 configuration hashes**, radio state, normalized firewall structure and boot ID were unchanged; GPSD and manager were not reloaded. [Before/after file hashes](source-hashes.json).

A persistent source backup and guarded CSS rollback were also verified for future reboot qualification. No reboot has been performed. Current rollback: `sh /root/whenandwhere-recovery-20261202/rollback-css.sh` (only uhttpd restarts). The pre-reboot RAM rollback remains `sh /tmp/pr3032-review-contrast-20261202/rollback.sh`. Full earlier feature-install recovery remains a separate layer; do not apply stale boot guards or restore old time caches/markers as evidence.

### GPSD service loss and recovery — qualified on live hardware

GPSD was stopped and restarted through its native init service, with an independently armed 90-second start safeguard. A fresh native receiver observation reported **connection failed after 24 seconds**; the native observer returned to **locked, 3D fix**, 57 seconds from test start. The existing verified synchronization history was identical throughout. Only GPSD's service PID changed; source hashes, all 32 configuration hashes, radio, firewall and boot identity were preserved. No manager reload, source override or forced clock update was used.

An initial test-harness stop check raced procd's asynchronous termination; its `finally` recovery restored the daemon. The completed test waited for actual process exit before checking the receiver error. This was a harness correction, not an observed firmware fault.

### NTP peer fault — limited live coverage

Actual BusyBox `ntpd` ran for **20 seconds in `-w` query-only mode**, without `-S` callbacks: the already configured reference replied, while a controlled loopback peer with UDP 123 verified unbound timed out. Both probe processes were removed. No native setting, marker, synchronization history, source, firewall or service state changed. The run avoided the hourly cron boundary.

This validates the installed binary's non-setting peer response/timeout path. It **does not qualify selected native NTP-source operation, continual-daemon faults, successful clock setting or clock accuracy**. Native source-switching/cadence changes were not made.

### Hardware still pending

- **Physical USB unplug/reconnect:** requires hands-on receiver removal; GPSD service-stop results are not substituted for a physical test.
- **Selected network GPS:** both current native DTD-link neighbor probes returned no usable receiver observation. This is a reference-availability/coverage gap, not proof of a defect; no remote source was forced.
- **Full selected-source NTP faults:** separate from the non-setting transport probe above; no live NTP mode or native cadence changes were made.
- **Reboot/startup:** persistent backup, rollback and pinned LAN/WAN access checks are ready. Awaiting explicit clarification of the earlier owner instruction “Do not reboot.” No firmware reinstall or radio change is proposed.

## Four review threads — implementation ready for re-review

| Thread | Implemented | Still open |
|---|---|---|
| [Compact renderer/design](https://github.com/aredn/aredn/pull/3032#discussion_r4759716004) | Direct native marker/cache reading; no dynamic time/GPS-module require on status rendering | Maintainer review of complexity, and the owner's retained colored-badge design |
| [Assisted-reader labels](https://github.com/aredn/aredn/pull/3032#discussion_r4759742279) | New ARIA labels/status roles removed | Maintainer sign-off |
| [Automatic dialog refresh](https://github.com/aredn/aredn/pull/3032#discussion_r4759767344) | Static snapshot; native close/reopen updates it | Maintainer sign-off |
| [Native popup layout](https://github.com/aredn/aredn/pull/3032#discussion_r4759829210) | Integrated into native Time dialog; explicit stable two-column fields and lowercase captions | Maintainer sign-off |

Tests, internal documentation and screenshots remain only on the separate validation branch, outside the upstream production diff. No thread is self-resolved. The owner prefers the colored badge in `11:20 pm PST [LOCKED · GPS]`; the maintainer's colored-text preference remains unresolved, not accepted or overridden by this report.

## Future Local PC compatibility — external dependency

At this check, [#3058](https://github.com/aredn/aredn/pull/3058) is **open and unmerged**, proposal HEAD `bead331f8cf1f09d209ce82233b4b068b11358aa`. Nothing from it was merged or cherry-picked into #3032.

An isolated native-ucode probe executed its actual current Time handler on HUB-5's interpreter with **both `system()` and filesystem writes mocked**. A successful clock command wrote `pc`; a failed command (exit 1) **also wrote `pc`**. This is a failed success-gating contract in the unmerged proposal, not an actual clock change on HUB-5 and not a verified-PC signal.

Current #3032 therefore treats the marker as **LOCAL PC / Local PC, manual and unverified**, preserving independent GPS health and never borrowing GPS/NTP synchronization timestamps or ages. Existing native/browser source-transition fixtures cover this conservative behavior.

After #3058 is actually merged, inspect the final clock-command result handling, integrate only the approved upstream baseline, preserve both PC controls and the fixed Time diagnostics, then perform combined native/browser validation and authorized actual PC-setting tests. Until then this lane cannot be signed off.

## Evidence

[Machine-readable summary](summary.json) · [Current UI images](../../images/time-status-review-20261202/README.md)

All screenshots are **offline replays of fresh actual HUB-5 HTTP/CSS**, not direct live-browser captures. Simulated fixture coverage is counted separately. Raw HTTP, backups, configurations, private network inventory and authentication are not published.

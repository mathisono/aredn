# WhenAndWhere native validation and HUB-5 preview — 2026-12-01

## Source and scope

- [Draft PR #3032](https://github.com/aredn/aredn/pull/3032), production branch `feature/gps-time-status-ui`, HEAD **`9c3b8c10638e0a60f2b3cd93633a225b730ec60e`**.
- Upstream baseline **`c3fb154b808b10a29962c41a77302116ffaae7eb`**; fetched fork/upstream and verified ancestry. Production diff: **10 files, +829/−9**. No production edits or commits were needed in this validation pass.
- This report, tests and screenshots exist only on fork branch `dev/whenandwhere-native-validation-20261201`, based on that exact candidate. The original `dev/whenandwhere-validation` and `dev/whenandwhere-pre-review-20261201` branches were preserved.
- Status badge CSS/geometry, clock/timezone typography, placement and native health refresh are retained. Details are a **static two-column Time dialog snapshot**, with 12 explicit fixed-position fields and lowercase captions. No new status roles/ARIA labels or dynamic status-page module loading.
- No new USB detection, dependencies, GPSD transport/poll cadence, time-source policy, synchronization cadence, accuracy/PPS measurement, background collector, firmware change or DEV-1 action.

## Verification results

| Check | Current upstream source | Installed-compatible source |
|---|---:|---:|
| Native GPS/cache logic | 40 | 40 |
| Native transport mock/source checks | 5 | 5 |
| Native time evidence and atomic writers | 81 | 81 |
| Actual helper argument/exit path | 8 | 8 |
| Actual manager with clock/config/service writes mocked | 32 | 32 |
| Actual health/popup renders and source-integrity checks | 345 | 345 |
| **Native fixture checks passed** | **511** | **511** |
| Compile six actual files + assert two removed routes absent | 8 | 8 |
| Browser status views | 1,216 | 1,216 |
| Browser popup views | 608 | 608 |

All listed native checks ran on **HUB-5's installed ucode interpreter**, in a private RAM staging directory with live state/clock/config writes mocked. The same source logic was exercised by an AREDN-compatible host ucode build. Compiled files: `health.ut`, `status/e/time.ut`, `timestatus.uc`, `gpslock.uc`, `gps.uc`, `aredn-time-status`. These are native ucode checks, not JavaScript-compatible substitutions; this is not a firmware build.

Additional controls: 10 unchanged-upstream manager checks, 10 exact-installed-baseline manager checks, seven real native-socket private-loopback GPSD cases, and 18 isolated shell cases (six baseline, six candidate clock updates, six hotplug callbacks). Shell syntax and executable modes were verified. Recorder failures do not affect native operation.

The 38 fixture scenarios cover disabled/discovering/missing GPS, discovery failure through its retry interval, waiting/2D/3D fix, unverified fix, successful/failed update, loss/unplug/GPSD failure and recovery states, network receiver, historical GPS after failure, NTP marker-only/one-shot/continual/unsynchronized/no-stratum/stale, simultaneous independent GPS and NTP, malformed/missing/future/mismatched records, HTML escaping, IPv4/IPv6/scoped and long hostname/device fields, and PC/GPS/NTP/unknown transitions. **Fixture states are simulated, not physical hardware claims.**

Both browser matrices cover widths **320, 375, 768, 960** × Light, Dark, Color-blind, High-contrast × authenticated/public status. Fixed field ordering, wrapped text via DOM Range, unchanged badge geometry/colors and normal timezone styling passed. Native HTMX tests preserve a staged setting through three health refreshes, Done/reopen, and Cancel; the popup remains a snapshot and reopening obtains a new snapshot. Removed `u-time-status` requests: **0**; page errors: **0**.

Compact rendering uses one marker snapshot and no dynamic modules. Source-specific reads/stat calls skip unrelated time metadata; [operation records](compact-io.json) document this. The guarded inline readers were retained after review: consolidating them further offered no demonstrated simplification without losing evidence distinctions. No latency/CPU improvement is claimed.

## HUB-5 deployment and integrity

- Verified **MikroTik hAP ac3, AREDN 4.26.10.0**, official WhenAndWhere installation, selected local receiver `/dev/ttyACM0`.
- Built from exact installed source, not a current-main file overlay. Kept legacy timezone parsing, all native Time settings/Advanced/PUT/DELETE handlers and the entire legacy native GPS time/location body/source/cadence. Only best-effort outcome observations were added; native marker behavior is preserved. [Three legacy-base differences from upstream candidate](hub5-4.26.10.0-compatibility.patch): Time template, preserved installed user stylesheet, GPS task. The zero-context patch is for source review; validate with `git apply --check --unidiff-zero`, not as a firmware-wide deployment recipe.
- **Eight files updated, two obsolete templates removed; two target files byte-identical** (`user.css`, `update-clock`). Ten resulting hashes, ownership and modes verified. [Full before/after SHA-256 and metadata](deployed-source-hashes.json). Every modified/removed file was backed up first.
- First attempt hit the absent shell `stat` command. The guarded EXIT trap restored all **12 original files**, and their original hashes were reverified before retry. Replaced the check with native `fs.stat`; the second installation succeeded. This was a deployment-script portability failure, not a GUI/native logic failure.
- Scoped native GPS task reload via `/tmp/mgr/gps` + manager **SIGUSR1**; manager PID unchanged. Only GPSD and uhttpd service PIDs changed. Native GPS discovery added one GPSD firewall rule; removed **only that new handle**, restoring the exact predeployment structure (ignoring volatile counters). No manager SIGHUP/reboot/network/RF restart.
- All **32 config file hashes unchanged from the pre-install snapshot**. Two `aredn` hashes changed earlier, while validation was still running: private content comparison showed only latitude/longitude updates, consistent with existing native GPS location updates. These earlier changes were not overwritten or misrepresented as deployment changes.
- Real receiver naturally reported **2D and then 3D fix**, and a **successful native GPS clock update** populated v2 history. No forced clock command, sync-mode write or simulated receiver/marker state was used on the node. No new ucode/manager/web render errors.
- Fresh authenticated `/a/status`, `/a/u-health` and native `/a/status/e/time` HTTP/CSS were captured after installation. An entirely intercepted offline replay passed **16 status/popup pairs**, covering all widths/themes, status refresh, static dialog, Done/Cancel and changed snapshot on reopen. **These screenshots are native HTTP replays, not direct live-browser captures.** No replay settings writes reached the node. Raw HTTP/config backups remain private.

## Fresh screenshots

All images below were newly generated from this revision; no November 25 evidence was reused. Full gallery: [image directory](../../images/whenandwhere-20261201).

| Scope | Desktop | Mobile |
|---|---|---|
| Actual HUB-5 compact status, native HTTP replay | [960 px](../../images/whenandwhere-20261201/hub5-http-status-light-960.png) | [375 px](../../images/whenandwhere-20261201/hub5-http-status-light-375.png) |
| Actual HUB-5 Time popup, native HTTP replay | [960 px](../../images/whenandwhere-20261201/hub5-http-popup-light-960.png) | [375 px](../../images/whenandwhere-20261201/hub5-http-popup-light-375.png) |
| Simulated successful GPS fixture | [Time popup](../../images/whenandwhere-20261201/fixture-popup-gps-success-960.png) | [Time popup](../../images/whenandwhere-20261201/fixture-popup-gps-success-375.png) |
| Simulated NTP-only fixture | [Time popup](../../images/whenandwhere-20261201/fixture-popup-ntp-only-960.png) | [Time popup](../../images/whenandwhere-20261201/fixture-popup-ntp-only-375.png) |
| Simulated unavailable information | [Time popup](../../images/whenandwhere-20261201/fixture-popup-gps-disabled-960.png) | [Time popup](../../images/whenandwhere-20261201/fixture-popup-gps-disabled-375.png) |
| Simulated LOCAL PC + independent GPS | [Time popup](../../images/whenandwhere-20261201/fixture-popup-pc-and-gps-960.png) | [Time popup](../../images/whenandwhere-20261201/fixture-popup-pc-and-gps-375.png) |

## Review status and limitations

The owner **retains colored status badges**. The maintainer's preference for colored text is **unresolved**, not accepted or represented as compliant. Other requested revisions are implemented but await maintainer review: removal of new ARIA/status roles, static dialog, no dynamic module loading on the compact page, fixed-position inline fields/lowercase captions, and no docs/tests/screenshots in the upstream diff. All four GitHub review threads were left unresolved; no review dismissal or merge was performed.

- [Compact rendering/badge design](https://github.com/aredn/aredn/pull/3032#discussion_r4759716004)
- [ARIA labels/roles](https://github.com/aredn/aredn/pull/3032#discussion_r4759742279)
- [No automatic dialog refresh](https://github.com/aredn/aredn/pull/3032#discussion_r4759767344)
- [Inline fixed-position two-column layout](https://github.com/aredn/aredn/pull/3032#discussion_r4759829210)

Contrast observations, deliberately not restyled: existing Color-blind status backgrounds with the existing foreground measure **2.70–2.71:1** for success/error badges; native Light-theme diagnostic subtitle styling measures **2.29:1**. These fall below 4.5:1 for normal text. Status words remain explicit; no new accessibility labels/roles were reintroduced. Further contrast/design changes need an owner/maintainer decision.

[PR #3058](https://github.com/aredn/aredn/pull/3058) remains **open/unmerged** at `bead331f8cf1f09d209ce82233b4b068b11358aa`. Its reviewed handler writes `pc` even if the date command fails. This implementation therefore labels **LOCAL PC** amber / **Local PC** and explains a manual, **unverified** update; no success time/age or GPS/NTP history is attributed to PC. Independent GPS health is retained. No cherry-pick/merge or PC clock-setting test occurred. Recheck the final successful-command guard and preserve both PC controls and these diagnostics when #3058 is actually merged upstream; combined native/browser validation remains outstanding.

Outstanding physical qualification: unplug/reconnect, GPSD fault/recovery, selected network GPS, controlled NTP-only/daemon faults, actual PC-to-node time setting, reboot recovery, and PPS/calibrated hardware accuracy. Simulated coverage is not a substitute. Native GPS success is not numerical accuracy certification. The separate completed 24-hour evaluation remains deferred/private and outside this PR.

## Rollback and next action

Guarded rollback is staged on HUB-5 at `/tmp/whenandwhere-validation-20261201/rollback.sh`; run `sh /tmp/whenandwhere-validation-20261201/rollback.sh` via the existing authorized HUB-5 SSH alias. It checks node/firmware/boot, archive digest and current source provenance before restoring all 12 originals and their ownership/modes, then restarts uhttpd and only the GPS task if it had been reloaded. `--verify-only` validates restoration in RAM without changing installed files. **Do not restore old live time markers/caches as invented history.** Private local file/config archives are retained; the node rollback directory is RAM-only and does not survive reboot.

After a future full GPS rollback/reload, allow native discovery to finish and recheck its known GPSD firewall side effect. Preserve pre-existing rules; remove only a newly introduced exact `tcp dport 2947 accept comment "gpsd"` handle attributable to that reload. Do not restore an entire stale firewall ruleset. The first failed installation exercised actual file restoration before GPS reload; post-reload rollback recovery has not been deliberately fault-injected.

The candidate is left installed for owner testing. Keep #3032 **draft** until owner GUI approval; do not merge. Recommended next steps are the outstanding badge/contrast decision, authorized physical fault tests if needed, and final #3058 integration only after upstream merge.

AI-assisted implementation/validation; hardware observations, simulations and replay evidence are separated above.

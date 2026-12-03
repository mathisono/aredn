# Network-GPS hardware follow-up — December 2–3, 2026

## Candidate and scope

- PR [aredn/aredn#3032](https://github.com/aredn/aredn/pull/3032), production HEAD **3603287bfed33db6e00b71351fd37739e38cfc3f**.
- Upstream comparison: `c3fb154b808b10a29962c41a77302116ffaae7eb`; **11 production files, +844/−13**.
- Hardware: HUB-5 and DEV1, MikroTik hAP ac3, AREDN **4.26.10.0**. HUB-5 runs the previously validated installed-source-compatible GUI variant.
- This follow-up adds **evidence only on the separate validation branch**. No production code, native clock/source-selection/cadence, radio or firmware changes were made for this test. No manual clock command or fabricated live marker/receiver state was used.

## Live hardware results

The owner moved the actual u-blox 7 USB receiver from HUB-5 to DEV1. BB5 and its attached hardware were not involved.

| Observation | Result and limitation |
|---|---|
| Physical receiver removal from HUB-5 | Local device disappeared; the GUI observer reported **GPS receiver has no device** and retained the historical successful clock update before the restart |
| DEV1 native discovery | GPSD started through the normal native retry path; actual receiver TPV/SKY observations reached a **3D fix** |
| HUB-5 network discovery | Unmodified native discovery selected DEV1's DTD-link GPSD endpoint; the bounded observer reported **Network / GPS locked (3D fix)** |
| Successful native network-GPS clock update | New current-boot success metadata and marker matched the selected network source; a later update followed the ordinary GPS cadence |
| NTP active with network GPS available | The active clock source was NTP while the independently reported network receiver remained locked |
| Follow-up observation | Same recovery boot, fresh network lock and another successful native GPS update; no additional restart was observed during that check |

Receiver presence or fix alone was **not** used to certify clock synchronization. The successful network update was supported by a `gps` marker and its matching success record: `sync_epoch = marker_mtime = 1796283598`, `sync_uptime = 705`; the receiver observation at uptime 704 reported network/3D lock. The selected source was DEV1, not a local device inferred from its TPV path. The later read-only check found another native success at uptime 1955.

DEV1 used the existing official firmware-matched `whenandwhere 0.2.0-r1` stack and 17 dependencies, installed before the receiver transfer. No packages were upgraded or removed. This test-node preparation does **not** add a package dependency to the PR.

## Browser checks and fresh screenshots

These are **offline browser replays of fresh actual HUB-5 HTTP/CSS**, not direct live-browser captures and not simulated receiver states.

| Actual captured state | Status/Time-dialog pairs | Result |
|---|---:|---|
| Physical receiver outage | 16 | Passed |
| NTP active with independently locked network GPS | 16 | Passed |
| Network GPS active with verified native clock update | 16 | Passed |
| **Total** | **48** | **48 passed** |

Each state covered **Light, Dark, Color-blind and High-contrast**, at **320, 375, 768 and 960 px**. The stored screenshots show selected 375/960 px views. All actual replay `pageErrors` and `contrastIssues` arrays were empty.

Checks covered the one-line clock/uppercase timezone/colored badge, native health refresh, text containment and contrast, 12 fixed Time-dialog fields, static snapshot, no removed `u-time-status` requests, updated snapshot after reopen, and Done/Cancel interactions without live settings writes. The network popup explicitly showed **GPS / GPS clock update succeeded**, **Network**, the selected endpoint and **GPS locked (3D fix)** in the expected fields. Mobile status and popup samples were visually inspected.

- [Screenshot index: all four network-GPS themes plus outage/NTP samples](../../images/network-gps-20261203/README.md).
- [Network-GPS replay results](network-replay.json) · [NTP plus GPS results](ntp-with-network-gps-replay.json) · [Physical-outage results](physical-outage-replay.json).
- [Evidence and screenshot hashes](summary.json).

## Uncommanded restart — unresolved

HUB-5 unexpectedly restarted during the handoff after a native GPS-task rescan was requested using its `/tmp/mgr/gps` flag and `SIGUSR1` to the verified manager PID. **No reboot, power-control, SIGHUP or whole-manager restart command was issued.** The owner confirmed they did not reboot or power-cycle HUB-5 either. The boot ID changed; the reset mechanism is unconfirmed.

The new boot initially had no inherited GPS success record. Native startup selected DEV1 and produced fresh successful update evidence. Normal network-GPS operation is therefore confirmed, but **uninterrupted physical handoff and controlled reboot/startup qualification are not passed**. Native startup and a later wireless-monitor reset were observed; service/RF continuity cannot be claimed across this event. No repeat live fault was attempted to reproduce it.

A separate **host-only native-ucode fixture**, using the exact installed `GPSReadLLT()` body with only the module wrapper and TCP destination adapted, reproduced an unbounded-read path: an open GPSD peer with an empty DEVICES response and no TPV did not return within a two-second observation window, then returned null fields when the peer closed. The healthy TPV control and the bounded GUI observer returned promptly. All three fixture expectations passed. The extracted reader-body SHA-256 is `9f09cc3ff0f62882fef7b23aa2cd402572599ab68c0c3d4b4eeef4b2d3626307`.

This is a **possible failure path, not established causality for the live restart**. No native synchronization/reader fix was added to this GUI PR. The current hardware and evidence do not establish clock accuracy, PPS accuracy or continuous discipline.

## Integrity and remaining coverage

- Protected native/GUI source hashes on both nodes were unchanged and rechecked after the hardware test. [HUB-5 installed-source manifest](hub5-source.sha256) · [DEV1 protected-source manifest](dev1-source.sha256).
- Native GPS updated latitude/longitude in the two `aredn` configuration copies on each node. DEV1 also acquired native GPSD configuration and exactly one TCP/2947 GPSD accept rule. Other archived configuration contents and DEV1's other normalized firewall structure were unchanged. Do **not** extend the earlier stylesheet-install's unchanged-configuration claim across these native location updates.
- DEV1's boot was preserved. GPSD started as expected; DNSmasq also changed PID without an agent DNS restart command. The native DNS monitor can restart it, but the exact trigger was not traced. HUB-5's cross-boot PIDs/firewall handles are not claimed identical.
- Physical removal/error presentation and normal selected network-GPS operation now have real hardware coverage. Full physical return/reconnect and uninterrupted handoff remain unqualified. The receiver remains on DEV1.
- The earlier GPSD service recovery test remains a separate qualified case. The earlier bounded query-only NTP response/timeout probe is **not** full selected-source NTP fault qualification. Controlled reboot/startup remains unqualified.
- Four review threads remain open for maintainer sign-off, including the unresolved badge-versus-colored-text preference. This hardware update does not resolve them.
- [PR #3058](https://github.com/aredn/aredn/pull/3058) was still open/unmerged at publication preparation, HEAD `bead331f8cf1f09d209ce82233b4b068b11358aa`. It was not integrated; final merged PC-setting behavior and combined UI tests remain pending.

The [previous native/browser, contrast and GPSD-recovery report](../time-status-review-20261202/RESULTS.md) remains a dated record of that earlier run; this report supersedes its network-GPS availability and physical-removal coverage notes. Raw HTTP, GPS coordinates, configuration archives, authentication and private access/rollback helpers are not published. The separate 24-hour accuracy study remains outside this PR and was not restarted.

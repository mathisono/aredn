# NTP source handoff — 2026-12-04

Candidate: `db197afe` on PR #3032. Assistance: OpenAI Codex GPT-6 through OpenClaw.

## Finding and change

Merged PC-time commit `b28374b8` sets the node clock once and writes `pc` to
`/tmp/timesync`. It does not disable NTP, change its schedule, or block GPS.
Scheduled NTP success already writes `ntp`. Continuous NTP callbacks previously
only invoked the metadata recorder, which rejects records unless the marker
already says `ntp`. This could leave PC displayed after NTP resumed synchronization.

The callback now writes `ntp` for step/stratum/periodic reports with stratum 1–15,
then records metadata. Unknown, malformed, and unsynchronized reports do not
replace PC/GPS markers. An unsync report while NTP is selected still records NTP
as unsynchronized. This reports daemon state, not an exact clock-update timestamp.
No GUI, badge, color, clock-setting command, schedule, or source-selection setting changed.

## Verification

Run from the candidate checkout, with the host ucode executable and its modules:

```
python3 test-handoff.py --root /path/to/candidate --ucode /path/to/build/ucode
sh -n files/etc/hotplug.d/ntp/20-time-status
git diff --check HEAD^
```

- 225 isolated shell callback cases passed: five initial source markers, five
  actions, nine stratum inputs, recorder failure, and marker-before-metadata ordering.
- Actual recorder/classifier integration passed PC, local GPS, and network GPS
  transitions to synchronized NTP and then unsynchronized NTP.
- Unknown/unsynchronized NTP preserving PC and marker-write failure passed.
- Existing native ucode suites rerun: 81 time-status/source checks, 29 PC
  timestamp/handler checks, 8 helper-argument checks passed.
- Shell syntax and whitespace checks passed.

All test writes were redirected to temporary directories; no live node clock or
radio hardware was touched. Physical continuous-NTP handoff remains unverified.
GPS receiver lock alone still does not establish a clock update. The existing
native GPS failed-command marker behavior was inspected but not changed here.

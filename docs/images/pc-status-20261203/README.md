# PC status UI — December 3, 2026

Source: PR #3032 production commit `4ad968fd`.

These are Chromium screenshots of the actual ucode templates rendered with **simulated inputs**, not live node HTTP or live hardware captures. Fixture: PC is the last reported clock source, GPS independently has a local 3D fix. The PC clock update is unverified and no successful synchronization time is fabricated. Native styles, light theme, desktop 960px and mobile 375px. Popup captures use a tall viewport to show every section without clipping.

- [Desktop main status](fixture-status-pc-and-gps-960.png)
- [Mobile main status](fixture-status-pc-and-gps-375.png)
- [Desktop Time dialog](fixture-popup-pc-and-gps-960.png)
- [Mobile Time dialog](fixture-popup-pc-and-gps-375.png)

The Time dialog describes PC in its existing Time status fields; the redundant PC section and long explanation have been removed. GPS and NTP retain their own sections. The main badge reads PC, with independent GPS health. No node clock was changed, and this is not evidence of a live PC synchronization test.

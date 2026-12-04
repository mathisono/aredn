# PC status UI — December 3, 2026

Source: PR #3032 production commit `ed8e980c10ac6e86ea2148d578d615264fc5f00e`.

These are Chromium screenshots of the actual ucode templates rendered with **simulated inputs**, not live node HTTP or live hardware captures. Fixture: PC is the last reported clock source, GPS independently has a local 3D fix. The PC clock update is unverified and no successful synchronization time is fabricated. Native styles, light theme, desktop 960px and mobile 375px. Popup captures use a tall viewport to show every section without clipping.

- [Desktop main status](fixture-status-pc-and-gps-960.png)
- [Mobile main status](fixture-status-pc-and-gps-375.png)
- [Desktop Time dialog](fixture-popup-pc-and-gps-960.png)
- [Mobile Time dialog](fixture-popup-pc-and-gps-375.png)

The Time dialog contains separate PC, GPS and NTP sections. The main badge reads PC, with independent GPS health. No node clock was changed, and this is not evidence of a live PC synchronization test.

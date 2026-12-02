# December 2 HUB-5 UI evidence

These images replay **fresh actual HUB-5 native HTTP responses and served CSS offline** in Chromium. They are **not direct live-browser captures and not simulated receiver-state fixtures**. Four themes and desktop/mobile sizes are included. Only the health section and Time dialog are captured; raw pages, configurations, network inventory, authentication and device logs are not published.

Production revision: `3603287bfed33db6e00b71351fd37739e38cfc3f`. Installed firmware: AREDN 4.26.10.0-compatible source variant.

`hub5-gpsd-outage-*` images use responses captured during the actual guarded GPSD service outage. Replays verify the error badge/receiver state while preserving earlier successful clock history, then verify the captured native recovery in eight theme/width pairs. They do not represent a physical unplug test.

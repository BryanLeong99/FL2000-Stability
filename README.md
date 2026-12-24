# FL2000 Stability 0.1.1
Experimental Apple Silicon user-space driver for Fresco Logic USB-to-HDMI
(USB VID:PID **1d5c:2000**). Prepared 24 December 2026 for Bryan's M3 MacBook Air.

## Status
**Experimental source release.** The Apple Silicon build and local tests passed on an M3 MacBook Air. No prebuilt binary is included. Built from the public GPL-2.0
[fl2000-mac 0.4.11](https://github.com/GatoHusmeador/fl2000-mac/tree/7773427)
source at commit prefix `7773427`. The public upstream code supplies the real
USB protocol, HDMI initialisation, private CGVirtualDisplay, ScreenCaptureKit,
Metal processing, USB transfers and EDID handling. The fork changes recovery, buffering and USB transport diagnostics.
The register programming and pixel format protocol remain upstream.

The confirmed hardware ID and 5 Gbps connection match the upstream target.
The HDMI bridge variant and monitor handshake remain unverified. The M3 MacBook Air built and launched 0.1.1 successfully. The program writes volatile adapter
registers, never intentionally writes adapter EEPROM, and needs Screen Recording.
It uses private macOS APIs that may change. Do not judge 60 FPS solely from the
virtual display's reported refresh rate.

## 0.1.1: black-screen investigation
The 0.1.0 test on Bryan's Mac passed the local checks, but every stream
reported zero completed USB frames despite capture activity and a USB 3 link.
This build logs every USB interface/alternate/endpoint descriptor, selects
only documented FL2000 bulk OUT layouts, logs libusb submission/completion
errors and counts a frame only after all data chunks and its ZLP complete.
Partially queued slots retain their frame buffer until callbacks finish.
Zero successful USB frames stop startup before a virtual desktop is created.
A zero-frame link check is no longer interpreted as a slow 1080p link.
A missing adapter must be observed on three consecutive polls before resetting
the retry budget while waiting.

Start with the default interface preference. If the initial log shows both
interface 0 alt 1 and interface 1 alt 0 exposing bulk OUT 0x01, and default
streaming still fails, the experimental alternate can be tested separately
with the app quit and adapter unplugged:
```sh
defaults write com.bryandev.fl2000stability preferStreamingInterface -bool YES
```
Restore the upstream preference via:
```sh
defaults delete com.bryandev.fl2000stability preferStreamingInterface
```
The alternate deliberately leaves interface 0 at alt 0 while it claims
interface 1 alt 0, so duplicate bulk endpoints are not intentionally active.
The hardware may require control alt 1, so this is only a diagnostic trial.
The tester reported that the adapter was working after enabling the alternative interface and reconnecting. A fresh runtime log confirming the selected interface and sustained frame rate is still pending. Keep the original
driver paused during tests; quit the app before switching the preference.

## Changes in this preview
* Start adaptive USB buffering at four queued frames (upstream starts at two);
  deepen to six on missed frames and relax only after 180 quiet seconds,
  retaining at least four. More buffering trades modest extra latency for
  tolerance of scheduling jitter under CPU load.
* Raise the minimum fast-watchdog window to 120 ms; serialize slow recovery
  register writes and recheck completions under the watchdog lock.
* Avoid resubmitting slots if pending cancellations fail to drain. Reset
  watchdog/GPU-error counters for each session; reject callbacks from stale
  capture streams and drain the capture queue before releasing its buffers.
* Limit stalled-stream recovery to three internal retry attempts, and request
  a full restart after about eight seconds without completion (timer and
  teardown delays may increase the elapsed time).
* Use exponential delayed full retries (2, 4, 8, 16 seconds) and pause after
  five failures. A physical disconnect detected during polling or the
  explicit **Retry connection now** menu action resets this policy.
  Ninety seconds of sustained USB completion progress also resets it.
* Detect a start with no complete capture frames within 15 seconds while
  displays are awake. A static screen can legitimately produce few new captures
  after the first frame, so it is not treated as stalled based on idle FPS.
* Add a menu line and five-second local log telemetry for USB completions/sec,
  capture callbacks/sec, stalls and USB errors. These are different metrics
  from actual physical presented frames.
* No upstream automatic update/network updater; no raw stalled-frame dumps.
  Separate app name, preferences, permissions and log file. Original source
  licensing is preserved. No kernel extension or lowered SIP needed.

## Build on your Mac (one-time)
1. Unzip the file and open Terminal in the extracted FL2000-Stability folder.
2. Prerequisites: native Apple Silicon terminal, macOS 14 or later (actual
   compatibility depends on private APIs), Xcode command line tools
   (`xcode-select --install`) and Homebrew (`brew install libusb`).
3. Run:
   ```sh
   ./build.sh
   ```
   The script runs the portable recovery test, upstream macOS unit tests,
   GPU conversion test (no adapter needed), then compiles and ad-hoc signs
   `source/FL2000 Stability.app`. It stops on a failed test or build. No
   original service or application is changed by build.sh. If a GPU test
   fails, report the output before trying the app.

## First trial
1. Keep the MacBook lid open so the native screen remains accessible. Unplug
   the FL2000 adapter, quit other USB display software temporarily (including
   DisplayLink/UDisplay for the isolated baseline) and close other FL2000
   replacements. Leave the original driver installed.
2. Pause the original Fresco 1.5.2 driver using:
   ```sh
   ./legacy-driver.sh pause
   ./legacy-driver.sh status
   ```
   The helper uses launchctl on the two known original service labels (admin
   password may be required). It records which loaded services were paused,
   and does not delete or persistently disable them. Do not continue if a
   legacy process is still running. This must be rechecked after reboot/login.
3. Run `./launch.sh`. If blocked because the locally built app is ad-hoc
   signed and not notarised, inspect the source first; use macOS's per-app
   Privacy & Security **Open Anyway** only if you trust this build.
4. Grant Screen & System Audio Recording permission for **FL2000 Stability**
   in System Settings, quit and reopen the app. Connect the adapter directly
   via your USB 3 adapter and select HDMI on the monitor. Choose Extend Display
   if macOS asks. Use 1920x1080 at 60Hz initially.
5. Find the **FL** icon in the macOS menu bar. If it gives up, inspect the
   displayed status or choose Retry connection now. Do not repeatedly restart a
   device that has lost picture while USB is reporting successful transfers:
   unplug USB, wait five seconds and replug. If actual HDMI output is black but
   macOS has a virtual display, the hardware/bridge may need diagnosis.

## Rollback
Quit FL2000 Stability from its menu and disconnect the Fresco USB adapter.
Run `./legacy-driver.sh resume` to restore services originally paused. If you
never ran pause, resume changes nothing. Reconnect your original adapter.
No firmware update or permanent legacy driver change is intended.

## Measure the baseline and stability
The menu shows rates; the **Show log** item opens
`~/Library/Logs/FL2000Stability.log`. Log includes recovery events but no raw
screen frames. It may contain device and OS details, so inspect it before
sharing. Disable HDR if needed, set monitor to native resolution, and keep
other USB traffic isolated for the first test.

| Test | Goal |
| --- | --- |
| Idle desktop, 5 min | Output stays on and USB completions near configured FPS |
| Scrolling or 60-fps motion, 5 min | Smooth image without flashes |
| Heavy workload (e.g. build a project), 10 min | No repeated disconnect/reconnect; monitor CPU, USB/capture rates and stalls |
| Sleep/wake, lock/unlock, HDMI and USB replug | Restore picture without an infinite retry loop |
| 1080p60 vs 720p60 if needed | Compare colour, bandwidth fallback and real motion |
| Long session, 1–2 hours | Detect heat or USB path instability |

In Activity Monitor, inspect FL2000Display CPU use, WindowServer and GPU History.
USB rate reports completed transfers, not proof of an image on the monitor.
Compare actual motion by eye or with an external camera. A fixed latency increase
from the four-frame queue is expected relative to two frames. Report counts of
visible blackouts and any changes to the display arrangement. An uncompressed
1080p60 stream requires about 373 MB/s continuously, even with a still desktop;
no driver can guarantee 60 FPS when hardware or the bus cannot supply it.

## Provenance and tests
Original upstream source and README, testing instructions, contributor guide,
GPL-2.0 license, original Makefile and existing unit/GPU tests are included in
source/. The bundled Makefile has been replaced with a minimal local build;
upstream optional icons and unrelated CLI tools are not included in this preview.
The new code is GPL-2.0 as well. libusb is linked dynamically from the user's
Homebrew installation and its license is copied into the locally built app.
Upstream project: https://github.com/GatoHusmeador/fl2000-mac
Hardware reference: https://github.com/FrescoLogic/FL2000

Verified on Linux: portable recovery and USB layout tests, shell syntax, plist parse and Makefile dry-run. The local Mac build, application signature and unit/GPU tests passed on an M3 MacBook Air. The tester reported working output after the alternate-interface trial. Sustained FPS, colour accuracy, CPU-load stability and sleep/wake are pending physical validation.

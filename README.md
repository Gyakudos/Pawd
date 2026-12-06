# Pawd â€” PC Device Test App

**Version:** `001.002.002.2026` (Major.Minor.Sub.Year) Â· **Repository:** https://github.com/Gyakudos/Pawd

A local PC application for detecting plugged-in devices and running guided test walkthroughs.
The current release covers **Android phones** (with a companion on-phone self-test app installed over ADB)
and **game controllers / joysticks**, plus built-in session recording and shareable test reports.

## Features

- Enumerates present Plug and Play / USB-related devices on Windows through the in-process SetupAPI (`pnp.py`) â€” no per-request PowerShell processes. PowerShell is only a fallback if SetupAPI is unavailable.
- Highlights likely **Android** candidates and **game controller** candidates (Xbox, PlayStation, Nintendo, generic HID, wheels, flight sticks) based on device class/name/VID/PID.
- Tabbed interface: **Android phone** walkthrough and **Game controllers** walkthrough, with step progress saved in the browser.
- **Tri-state step results**: every walkthrough step can be marked **Pass**, **Fail**, or **Skip** (or left not tested), with progress and summary counts reflecting all states.
- Shows ADB availability and connected ADB devices (PATH or local install).
- **Install ADB (Platform Tools)** button to download/extract Android Platform Tools locally into `tools/platform-tools` (Windows).
- **Install Flutter SDK** button to download/extract the latest stable Flutter SDK locally into `tools/flutter` (Windows).
- Step-by-step **Android phone test walkthrough** with progress tracking, including:
  - Connection, USB mode, PC detection, trust/authorization
  - Optional ADB communication check
  - Launch of the on-device self-test suite
  - File access (MTP) check
  - Touchscreen and biometric checks
  - Charging and reconnect consistency checks
- **On-phone self test app** (`com.pawd.selftest`) that covers:
  - Touchscreen and multitouch (grid coverage, pointer IDs, max simultaneous touches)
  - Display (full-screen solid colors + gradient for dead pixels/tint)
  - Speaker and microphone (routed left/right/earpiece tones, live mic meter, record + playback)
  - Camera and torch (front/back preview, photo capture, flashlight toggle)
  - Biometrics (real system `BiometricPrompt` / fingerprint authentication)
  - Sensors and battery (accelerometer, gyroscope, magnetometer, light, proximity, pressure, battery telemetry)
  - Vibration motor (short, long, patterned haptics)
  - Buttons and keys (volume, camera/shutter, headset hook detection)
  - GPS and location (live fix, provider, accuracy, GNSS satellite usage)
  - System info and connectivity (device, display, memory, storage, battery, network, cameras, USB, feature support)
- **Install & launch on phone** button: installs the bundled APK (`-r -g`), wakes the phone, dismisses the keyguard, keeps the screen on, and opens the test dashboard.
- **Auto-launch on connect** toggle: a background watcher polls ADB every 6 seconds and prepares/launches the phone as soon as an authorized device appears. The setting persists in `pawd-config.json`.
- **Controller auto-open** toggle: a watcher polls PnP every 5 seconds and switches to the controller walkthrough when a new controller appears.
- **Live controller input panel**: reads XInput/DirectInput state directly through `ctypes` (`controller.py` / `dinput.py`) at ~10 Hz and visualizes every button, both analog sticks, triggers, D-pad, and battery level on an on-screen gamepad. The stick position view polls at ~20 Hz. Player index 1-4 can be selected.
- **Live controller view**: a full-size gamepad view in the **Live controller** tab (or via **Go to live controller view**) with button glyphs that switch to match the detected controller family (PlayStation, Nintendo, or Xbox), plus exact stick positions and a drift check directly underneath. Shows detected devices, active input source, observed inputs, raw stick/trigger movement, and battery level.
- **Demo mode**: a synthetic controller cycles all buttons, sticks, and triggers so the walkthrough and visualization can be exercised without physical hardware.
- **Rumble / haptics test**: pulses left/right XInput motors with adjustable intensity and duration, plus presets (strong, light, left-only, right-only). Simulated in demo mode.
- **Auto-completing walkthrough**: observing all face buttons + bumpers, stick movement, and trigger/D-pad input checks off the corresponding controller walkthrough steps and adds recording markers.
- **Session recording** panel: records the Pawd window/tab or a webcam as WebM video using browser `MediaRecorder`, stores files next to the app in `recordings/`, and saves walkthrough step completions as timeline markers in a JSON sidecar.
- **Test reports** panel: generates a self-contained HTML report with pass/fail/skip results, device details, observations, session notes, and links to recordings. Open a report and use the browser's **Print â†’ Save as PDF** to export a PDF. Reports are stored next to the app in `reports/`.

## Requirements

- Windows PC
- Python 3.11+ (uses standard library only)
- **No browser required** â€” the native app embeds WebView2 (runtime is already present on Windows 11 and most Windows 10 installs). A Chromium-based default browser is only used as a fallback if the embedded webview cannot start.
- Internet access for the in-app ADB installer (downloads from Google)

Optional for deeper Android checks:
- USB debugging enabled on the Android device (for ADB and the on-phone app)

## Windows setup

For a quick Windows install (installs Pawd, the bundled Android APK copy, ADB Platform Tools, and the latest stable Flutter SDK):

`powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup-windows.ps1
`

Options:
- `-InstallDir <path>` (default: `%LOCALAPPDATA%\Pawd`)
- `-SkipAdb` / `-SkipFlutter`
- `-NoShortcut`

You can also install ADB/Flutter from inside Pawd using the **Install ADB (Platform Tools)** and **Install Flutter SDK** buttons.

## Run

For the native desktop window (starts the server and opens a chromeless app window):

```powershell
python desktop.py
```

For the browser-only version:

```powershell
python server.py
```

Then open:

- http://127.0.0.1:8765 (source server) or http://127.0.0.1:8766 (packaged desktop app)

To use a different port:

```powershell
$env:PORT=9000; python server.py
$env:PORT=9000; python desktop.py
```

The native launcher hosts the UI in a single embedded WebView2 window (via the vendored
`pywebview`/`pythonnet` packages in `vendor\`) â€” it does **not** depend on Opera, Chrome,
or Edge being your default browser. Use the **Test app** and **Live controller** tabs at the top;
the stick position gauges and drift check sit directly below the gamepad in the Live controller
tab. Closing the Pawd window shuts the local server down.

If the embedded webview is unavailable, Pawd falls back to the system default browser:
Chrome, Edge, Brave, and Vivaldi use Chromium `--app=` mode; Opera/Opera GX ignores
`--app=URL`, so the space-separated `--app URL` form is used instead. Non-Chromium
defaults open in a regular browser window.

The launcher logs to `pawd.log` and keeps its isolated browser profile in
`pawd-webview-profile\`, both next to the executable. Use
`python desktop.py --server-only` to run just the server.

## Build the desktop app

```powershell
$env:PYTHONPATH = 'F:\Pawd\vendor'
python -m PyInstaller --noconfirm --clean --onefile --noconsole --name pawd `
  --icon "pawd.ico" --add-data "static;static" --add-data "pawd.ico;." `
  --add-data "vendor;vendor" `
  --hidden-import controller --hidden-import dinput --hidden-import pnp `
  --hidden-import __future__ --hidden-import webview `
  --hidden-import webview.platforms.winforms --hidden-import clr `
  --hidden-import clr_loader --hidden-import bottle --hidden-import proxy_tools `
  --hidden-import cffi desktop.py
```

`PYTHONPATH` must point at `vendor` during the build so PyInstaller's analysis can find
the bundled webview/runtime packages; without it the build logs missing hidden imports
and the resulting `pawd.exe` fails at startup with `No module named '__future__'`.

The result is `dist\pawd.exe` with the Pawd icon. Double-clicking it opens the native app
window. The bundled UI and APK are unpacked to a temp folder at runtime;
`pawd-config.json`, `pawd-controller-maps.json`, `pawd.log`, `pawd-webview-profile\`,
`tools\platform-tools`, `recordings\`, and `reports\` are stored next to the executable.

## Session recording

Use the **Session recording** panel to:

1. Choose **Screen / window / tab** (the browser will ask which surface to share) or **Webcam**.
2. Click **Start recording** and run through the walkthrough. Checking a step adds a timestamped marker.
3. Click **Stop & save**. The WebM file is uploaded to the local server and appears in the recording list with playback.

Recordings are stored in `dist\recordings\pawd-<category>-<timestamp>.webm` with a matching `.json`
metadata file containing duration, markers, completed steps, and selected device.
Screen capture requires a secure origin; `http://127.0.0.1` is treated as secure by browsers.
A GIF encoder is not bundled; WebM is the native recording format.

## Live controller input

Open the **Game controllers** tab to see the live gamepad panel. Pawd supports two input sources:

- **XInput** â€” Xbox pads and many generic "Xbox-compatible" gamepads.
- **DirectInput** â€” non-XInput devices such as PlayStation/DualSense pads, Nintendo Switch pads,
  generic HID gamepads, wheels, flight sticks, and joysticks. Uses `dinput8.dll` on Windows.

- **Player** selector chooses XInput slot 1-4 (or a DirectInput device index).
- **Input source** selector: **Auto** tries XInput first and falls back to DirectInput. You can also force **XInput**, **DirectInput**, or **Demo**.
- **Demo mode** switch turns on a synthetic controller that cycles every button and continuously moves sticks/triggers. Use it to verify the UI and auto-completion without hardware.
- The on-screen gamepad lights up for pressed buttons, moves the stick dots, fills trigger bars, and shows packet/battery info. The **Live input** label shows which source is active.
- The DirectInput device list under the controller status shows each enumerated joystick with a **rescan** link. Devices are also re-enumerated automatically every 5 seconds, so unplug/replug works.
- **Button mapping (DirectInput devices)** â€” expand this panel to remap any logical button to a raw button index (0-31), choose which raw axis feeds each stick/trigger, and invert axes. Click **Learn** and then press the physical control to capture it automatically. Mappings are saved per device GUID in `pawd-controller-maps.json`; **Reset to default** removes them. The live state also exposes `rawButtons` and `rawAllAxes` for troubleshooting.
- The **Observed inputs** line accumulates every input seen during the session; reaching full coverage checks off the walkthrough's buttons/sticks/triggers steps automatically.
- **Rumble** pulses the motors via XInput; **Stop rumble** forces them off. Rumble is not available for DirectInput-only devices (force-feedback is not implemented) â€” switch to XInput or use demo mode to exercise it. In demo mode the pulse is reported as simulated.
- **Battery test (LiPo controllers)** samples the battery over time in three modes: **Charge check** (level must rise), **Discharge check** (level must fall), and **Runtime benchmark** (level must fall, then estimates total runtime from the drop). Choose the same Player/Source as the live input panel, a duration in minutes, and a sample interval. The result and every sample are included in the generated report, and a passing result checks off the walkthrough's battery step.

Live input is polled only while the Game controllers tab is open, at 200 ms intervals, so it does not
add background load during Android testing. DirectInput is polled on its own daemon thread; if the
DLL is missing or initialization fails, Pawd continues with XInput and PnP detection only.

## Live controller and stick views

Both views live inside the single Pawd window. Open the **Live controller** tab at the top, or
use **Go to live controller view** / **Go to stick position view** in the Game controllers tab;
the latter scrolls straight down to the stick gauges. Switching back to **Test app** unloads both
views so they stop polling in the background.

The **Live controller** view (`controller-display.html`) shows a large Xbox-style gamepad that
mirrors the selected controller in real time. Immediately below it, the **Stick position** view
(`stick-view.html`) shows two large gauges with exact X/Y values (-1.00 to +1.00) for the left and
right analog sticks. It also has a drift check: **Set current position as center** stores a
reference, and **Spin to start drift check** requires one full rotation of each stick before the
test begins. Once both spins register, release the sticks and Pawd times how long each takes to
return to the stored center (a slow or incomplete return is flagged), then runs a 10-second
hands-off window that measures the largest deviation (> 0.04 is flagged as drift). This catches
both mechanical centering problems and electronic drift.

- Choose **Source** (Auto / XInput / DirectInput / Demo) and **Player** independently of the Test app view.
- Detected controllers are listed with family and VID/PID; buttons light up, sticks move, and trigger bars fill as input arrives.
- The readout accumulates every button seen and notes stick/trigger movement and battery level, which is useful when diagnosing pads that are connected but not sending input.

Some pads (for example the MSI GC300) can present in multiple modes: wired USB, a 2.4 GHz USB
adapter, or Bluetooth. Windows may enumerate the device but report a frozen/empty XInput state if
the pad is in the wrong mode, asleep, or not paired. Try wired mode first for confirmation, then
switch to the adapter/Bluetooth and re-pair as needed. Use **Rescan** in the DirectInput device list
after changing modes or ports. The GC300 reports a lithium battery; Pawd shows only its charge
percentage, with no battery-chemistry label. Its battery is read through XInput, which exposes only
four coarse levels (empty/low/medium/full), so charge/discharge tests on the GC300 need a longer
sample window to see a change.

## PlayStation DualSense

Pawd applies a DualSense default mapping by device name (USB or Bluetooth), so it survives changes
to the DirectInput instance GUID:

- Face buttons: â–¡ â†’ `x`, âœ• â†’ `a`, â—‹ â†’ `b`, â–³ â†’ `y` (the on-screen PlayStation glyphs match the physical layout).
- Shoulders `lb`/`rb`, Share/Options `back`/`start`, stick clicks `ls`/`rs`.
- **PS** â†’ `guide`, **touchpad click** â†’ `touchpad`, **built-in mic button** â†’ `mic`. All three are visible in both the Test app and Live controller views.
- Left stick `lX`/`lY` (Y inverted), right stick `lZ`/`lRz` (Y inverted), LT `lRx`, RT `lRy`.

The stick gauges and 10-second drift check work from the raw axes, so they also cover the DualSense's
slightly off-center at-rest values. A saved mapping in `pawd-controller-maps.json` overrides the
default; use **Reset to default** if you want to restore it.

When the DualSense is connected, Pawd reads a precise battery percentage and charging state directly
from its HID input report (`battery_hid.py`, read-only GET_REPORT/GET_FEATURE). USB reports 0x01 and
Bluetooth reports 0x31 are both supported. This is the source used by the battery test panel; no
chemistry label is shown.

For wireless use, Windows must complete Bluetooth pairing and install the HID gamepad service before
Pawd can read input. If Windows shows the controller as connected but no gamepad appears, remove the
pairing and pair it again. The built-in MediaTek adapter on the test machine failed DualSense mutual
authentication, so an experimental test-signed driver for the Broadcom `VID_19FF&PID_0239` dongle was
prepared; see `drivers/README-test-driver.md`. That experiment requires Windows Test Mode and is
documented separately â€” it is not part of the normal install.

## Console view

The top-level **Console** view is a generic shell for console testing. The **Console** selector
currently offers **PlayStation 5**, **Nintendo Switch**, **Switch Lite**, and **Switch 2**; an Xbox
Series X|S entry is present but disabled until that profile is added. A console profile is a
`consoleProfiles` entry plus a matching walkthrough in `stepSets`, and Switch profiles share a
single check engine in `app.js`, so adding another console does not require a layout rewrite.

Retail consoles do not expose internal telemetry (CPU/GPU temperature, fan RPM, USB electrical
data) to a PC, so Pawd cannot read those values directly. Each profile records what can be observed
from the PC and lets you enter readings taken with your own instrument:

- **USB charging check** â€” read a controller battery on the PC, plug it into a chosen console USB
  port for a set number of minutes, reconnect it to the PC, then read again. Pawd computes the gain,
  elapsed time, charge rate, and a good/bad verdict against a minimum-gain limit.
- **Controller pairing handoff** â€” watch the PC's controller list while pairing a controller to
  the console; Pawd records the moment it disappears from Windows.
  - PS5: DualSense.
  - Switch: Joy-Con.
  - Switch 2: magnetic Joy-Con 2.
  - Switch Lite: not applicable â€” controls are integrated, so this block is replaced by a note and
    the integrated-controls walkthrough step.
- **LAN reachability** â€” pings a console hostname/IP from the PC (`POST /api/ps5/ping`).
  - Switch: dock Ethernet or Wi-Fi.
  - Switch Lite: Wi-Fi only (no Ethernet dock).
  - Switch 2: dock wired LAN or Wi-Fi 6.
- **Temperature / fan log** â€” manually enter readings by zone (Â°C and optional RPM). Each reading
  is labelled GOOD or BAD with the exact reason, and trends are summarised.
- **Charge power log (Switch family)** â€” enter watts from a USB-C power meter, with optional volts
  and amps for traceability. If watts is left blank, Pawd calculates it from volts Ã— amps. Each
  reading gets a GOOD/BAD verdict against the editable watt limits, and the charging walkthrough
  step reflects both battery gain and watt readings.
- Model-specific walkthroughs:
  - **PS5** â€” power, HDMI, USB data ports, disc drive, rest mode.
  - **Switch** â€” handheld screen/touch, Joy-Con, dock HDMI, dock USB-A, wired/Wi-Fi, game card, sleep.
  - **Switch Lite** â€” handheld screen/touch, integrated controls, USB-C charging, Wi-Fi, game card, sleep.
  - **Switch 2** â€” Joy-Con 2, dock HDMI and wired LAN/USB, both USB-C ports, game card, sleep.

### Good vs bad measurements

The **Good vs bad â€” pass criteria** block holds editable limits used to classify every console
measurement:

| Limit | Default | Used for |
| --- | --- | --- |
| Max temp | 75 Â°C | Manual temperature readings |
| Min fan RPM | 0 (off) | Manual fan readings |
| Max ping | 100 ms | LAN ping average |
| Max loss | 0 % | LAN ping packet loss |
| Min charge gain | +3 % | Console USB charging check |
| Min charge W | 0 (disabled) | Switch charge power meter readings |
| Max charge W | 0 (disabled) | Switch charge power meter readings |

Set either watt limit to 0 to disable that side of the check. Each measurement shows **GOOD** or
**BAD** plus why, for example `88 Â°C > 70 Â°C limit`, `average 80 ms > 60 ms`, or
`18.4 W > 15 W limit`. Criteria are saved locally and included in reports, and each reading
stores the limits that were active when it was taken. The defaults are conservative starting
points, **not official Sony or Nintendo specifications** â€” adjust them to suit the console and test
conditions.

All console results are included in generated test reports. They are observational, not a substitute
for console hardware diagnostics.

## Test reports

Open the **Test reports** panel to:

1. Optionally enter a tester name and session notes.
2. Mark walkthrough steps **Pass** / **Fail** / **Skip** using the buttons on each step (the checkbox is a shortcut for Pass).
3. Click **Generate report**. Pawd captures the current device state, all three walkthroughs, observed controller inputs, PS5 console results, and the recording list.
4. Click **View** on a report, then use **Print â†’ Save as PDF** in the browser to produce a PDF. **Download** saves the standalone HTML file.

Reports are stored in `dist\reports\pawd-report-<timestamp>.html` with a `.json` sidecar summary.
The generated HTML is fully self-contained (inline CSS, no external scripts or fonts). Recording links
point back to the running Pawd server, so keep it running when viewing a report with video links.

## Build the Android app

The Android app is controller-first. It detects USB and Bluetooth gamepads through Android's
`InputDevice` API and shows live, deadzone-free button, stick, trigger, and D-pad values. It also
stores stick center and runs a 10-second hands-off drift check with a GOOD/BAD result. The existing
touch, display, audio, camera, biometric, sensor, vibration, hardware-key, location, and system
checks remain in the same app.

The phone app has no Gradle dependency and builds directly with the Android SDK build tools
(`aapt2`, `javac`, `d8`, `zipalign`, `apksigner`).

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "phone-app\build.ps1" `
  -Out "dist\pawd-android-001.002.002.2026.apk"
```

Defaults:
- SDK: `F:\dev\android-sdk` (override with `-Sdk`)
- Output: `static\pawd-selftest.apk` (override with `-Out`)
- Debug keystore: `phone-app\debug.keystore` (created on first build)
- App label: **Pawd**; version `001.002.002.2026` (version code 4)

Install the signed APK with `adb install -r <apk>`; no root is required. Android exposes paired
Bluetooth and recognized USB controllers to apps through input events, so no special USB permission
is needed to test them. PC-only Pawd features (XInput/DirectInput, PS5/Switch console charging, and
PnP inspection) remain in the Windows app.

## How it works

- `server.py` serves the frontend from `static/` and exposes:
  - `GET /api/version` â€” application version (`001.002.002.2026`)
  - `GET /api/devices` â€” PnP/USB device list plus ADB status
  - `POST /api/adb/install` â€” download and extract Android Platform Tools locally
  - `GET /api/flutter/status` - Flutter SDK availability (PATH/local install)
  - `POST /api/flutter/install` - download and extract the latest stable Flutter SDK locally (Windows)
  - `GET /api/phone/status` â€” ADB state, connected serial, whether the phone app is installed/running, APK availability
  - `POST /api/phone/start` â€” install + launch the phone self-test app
  - `POST /api/phone/stop` â€” force-stop the phone self-test app
  - `GET /api/phone/auto` â€” current auto-launch state and last auto-launch result
  - `POST /api/phone/auto` â€” enable/disable auto-launch (`{"enabled": true}`); persists to `pawd-config.json`
  - `GET /api/controllers` â€” detected game controllers with family (Xbox/PlayStation/Nintendo/generic/specialty), VID/PID, and auto-open state
  - `GET /api/controllers/auto`, `POST /api/controllers/auto` â€” controller auto-open state (persisted)
  - `GET /api/controllers/state?index=N&source=auto|xinput|dinput|demo` â€” live input snapshot with buttons, axes, triggers, and battery. `auto` tries XInput then DirectInput; the response `source` field reports which was used.
  - `GET /api/controllers/dinput` â€” DirectInput availability, error, and enumerated joystick devices
  - `POST /api/controllers/dinput/refresh` â€” force a DirectInput device rescan
  - `GET /api/controllers/mappings` â€” saved per-device mappings plus factory defaults
  - `POST /api/controllers/mappings` â€” save a mapping (`{"guid":"...","buttons":{...},"axes":{...},"triggers":{...}}`)
  - `POST /api/controllers/mappings/reset` â€” remove a saved mapping (`{"guid":"..."}`)
  - `POST /api/controllers/demo` â€” enable/disable synthetic demo input (`{"enabled": true}`); persisted to `pawd-config.json`
  - `POST /api/controllers/rumble` â€” pulse motors (`{"index":0,"left":0.6,"right":0.6,"durationMs":400}`)
  - `GET /api/controllers/battery` â€” current battery test session, samples, and result
  - `POST /api/controllers/battery/sample` â€” take one reading (`{"index":0,"source":"auto","record":false}`)
  - `POST /api/controllers/battery/start` â€” start a test (`{"index":0,"source":"auto","mode":"charge|discharge|benchmark","durationMs":900000,"intervalMs":5000}`)
  - `POST /api/controllers/battery/stop`, `POST /api/controllers/battery/reset` â€” stop or clear a session
  - `POST /api/ps5/ping` â€” ping a PS5 hostname/IP on the LAN (`{"host":"192.168.1.50"}`); returns reachability, packet loss, and average RTT
- `GET /api/recordings` â€” list saved recordings and metadata
  - `GET /api/recordings/file?name=...` â€” stream a saved WebM
  - `POST /api/recordings/save?name=...&meta=...` â€” upload a recording with base64url JSON metadata
  - `POST /api/recordings/delete` â€” delete a recording by name
  - `GET /api/reports` â€” list saved reports and summary metadata
  - `GET /api/reports/file?name=...` â€” serve a self-contained HTML report
  - `POST /api/reports/save?name=...&meta=...` â€” upload a report with base64url JSON metadata
  - `POST /api/reports/delete` â€” delete a report by name
- Device discovery uses the in-process SetupAPI helper (`pnp.py`), with PowerShell only as a fallback; ADB lookup uses `adb devices -l` when available.
- The UI lists detected devices, guides you through Android or controller checks, and drives the phone app.
- `controller.py` wraps XInput via `ctypes` (`xinput1_4.dll` / `xinput1_3.dll` / `xinput9_1_0.dll`) and provides `read_state()`, `rumble()`, `connected_indices()`, and `demo_state()`. It is imported by `server.py`, so PyInstaller bundles it automatically.
- Step results are stored in browser `localStorage` as `pass` / `fail` / `skip`; older boolean values are migrated to `pass` on load. Reports are assembled entirely in the browser as self-contained HTML, then uploaded to the local server.

## Notes

- Detection is heuristic; some phones may appear as generic USB/WPD devices depending on mode and drivers.
- Controller detection uses PnP names/VIDs and excludes system/bus HID entries, but generic HID game controllers may still be misidentified. Confirm with the walkthrough.
- Live input supports XInput and DirectInput devices. XInput pads also support rumble; DirectInput devices are mapped per-device via the mapping panel (auto or Learn), so PlayStation/Switch pads, wheels, flight sticks, and joysticks can appear in the live panel. Set the input source to `auto`, `xinput`, `dinput`, or `demo`.
- `POST /api/phone/start` grants runtime permissions at install time (`adb install -g`), so camera, microphone, and location prompts are pre-approved for the test app.
- The APK is signed with a local debug key, so Android may warn about installing from an unknown source; enable "Install unknown apps" for the ADB/USB installer if prompted.
- Auto-launch retries a failed attempt every 30 seconds while a device stays connected.
- The ADB installer places tools in `tools/platform-tools` within this app folder; it does not permanently modify system PATH.
- This is a local diagnostic helper, not a replacement for OEM/manufacturer test suites.






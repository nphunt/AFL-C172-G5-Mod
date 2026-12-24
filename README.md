# Garmin G5 for the Airfoillabs C172 NG Analog (X-Plane 12)
 
Puts two working Garmin G5s, a PFD and an HSI, in the panel of the Airfoillabs C172 NG Analog. They sit over the attitude and heading indicators, and you can turn them on and off from the Plugins menu.
 
**No Airfoillabs files are changed.** The aircraft's `.acf` and 3D models stay as they are. Turn the G5s off and the original gauges are back.
 
This is an unofficial mod based on [X-Plane/G5](https://github.com/X-Plane/G5) by Tiezheng Eric Xu, copyright Laminar Research.
 
<!-- Add a screenshot: put it in docs/panel.png and uncomment the next line. -->
<!-- ![Two G5s in the Airfoillabs C172 panel](docs/panel.png) -->
 
## Features
 
- **PFD and HSI in the 3D panel**, with clickable knobs and power buttons
- **Setup window** to drag the G5s around the cockpit with the mouse, one at a time or all together
- **Up to four extra copies**, for example on the right side of the panel
- **Pop-up windows** for both units
- **Autopilot heading fix:** the KAP 140 steers by the vacuum heading gyro, which drifts. While a G5 is shown and running, the gyro is kept matched to the G5's heading, so HDG mode flies the bug.
- **Realistic power-off:** turn the battery master off on the ground and the G5s count down 45 seconds, then shut down. In the air they stay on battery.
- **Circuit breakers:** a small plate at the lower left of the panel has a working breaker for each G5
- **Works with the [GI 275 mod](https://github.com/nphunt/AFL-C172-Gi275-Mod):** swap a G5 for a GI 275 from its menu (needs G5 mod 1.1.1 or later)
- Positions and settings are saved between flights
 
## Requirements
 
- X-Plane 12.4.4 or later
- Airfoillabs C172 NG **Analog** for X-Plane 12 (developed on version 1.1.0)
- [XLua](https://github.com/X-Plane/XLua/releases) 2.0.1 (included, nothing to download)
- Windows. macOS and Linux have not been tested.
 
## Install
 
### With the installer
 
The [C172 Panel Installer](https://github.com/nphunt/AFL-C172-Panel-Installer/releases/latest) finds the aircraft and installs this mod, the [GI 275 mod](https://github.com/nphunt/AFL-C172-Gi275-Mod) and XLua with one click. It also updates and removes them, and keeps your settings.
 
### By hand
 
1. Close X-Plane.
2. Download `AFL-C172-G5-Mod-v1.1.1.zip` from [Releases](https://github.com/nphunt/AFL-C172-G5-Mod/releases/latest), not "Source code", and copy its `plugins` folder into the aircraft folder:
 
   ```
   X-Plane 12/Aircraft/Airfoillabs/C172 NG ANALOG/
   ```
 
You should end up with:
 
```
C172 NG ANALOG/
└── plugins/
    └── xlua/
        ├── init.lua
        ├── include/
        ├── win_x64/
        │   └── xlua.xpl
        └── scripts/
            └── G5/
```
 
3. Load the C172 and choose **Plugins > Garmin G5 > Show G5s in panel**.
 
## Using it
 
| Action | How |
|---|---|
| Show or hide the G5s | **Plugins > Garmin G5 > Show G5s in panel** |
| Push the knob | Click the knob |
| Turn the knob | Click just left or right of the knob, or use the mouse wheel |
| Power on, or open the backlight page | Click the power button |
| Turn a G5 off | Hold the power button for 5 seconds |
| Open a pop-up | Click the G5's screen, or use the plugin menu |
| Pull or push in a breaker | Click it on the breaker plate, or use the setup window |
 
### Circuit breakers
 
Pulling a breaker cuts aircraft power to that G5 only. On the ground it counts down and shuts off; in the air it runs on its battery. The HSI's breaker also feeds the magnetometer, so pulling it removes magnetic heading from both G5s.
 
### Moving G5s and adding copies
 
Open **Plugins > Garmin G5 > Setup window**.
 
1. Tick **Move with the mouse**. A frame appears around each G5.
2. Drag a G5 or the breaker plate to move it. The mouse wheel moves it closer or further away.
3. Tick **Move all together** to keep the spacing.
4. Untick **Move with the mouse** to use the knobs again.
 
**Add PFD copy** and **Add HSI copy** place extra units on the right side of the panel. Copies mirror the original: same screen, same controls.
 
### Commands you can bind
 
For the HSI, use `laminar/g5_2/` instead of `laminar/g5/`, except for the two `panel_` commands.
 
| Command | Action |
|---|---|
| `laminar/g5/panel_toggle` | Show or hide the G5s in the panel |
| `laminar/g5/panel_setup` | Open the setup window |
| `laminar/g5/popup_toggle` | Show or hide the pop-up |
| `laminar/g5/knob_left`, `knob_right` | Turn the knob |
| `laminar/g5/press_knob` | Push the knob |
| `laminar/g5/power_press_knob` | Power button |
| `laminar/g5/breaker_toggle` | Pull or push in the circuit breaker |
 
## Settings
 
Edit `plugins/xlua/scripts/G5/config.ini`, then reload the aircraft. These are the ones most relevant to this mod:
 
| Setting | Default | What it does |
|---|---|---|
| `sync_autopilot_heading` | `1` | Keeps the heading gyro matched to the G5. `0` lets it drift. |
| `auto_power_off` | `on_ground` | When the 45-second shutdown applies: `on_ground`, `always` or `never` |
| `power_lost_countdown_s` | `45` | Length of the shutdown countdown, in seconds |
| `click_push_mm`, `click_turn_mm`, `click_power_mm` | `6.5`, `14`, `8` | Size of the click areas (radius) |
| `vx`, `vy`, `vg`, `va` | `62`, `74`, `68`, `105` | V-speed markers in knots. **Check these against your POH.** |
 
Units and start-up pages are in `settings.ini`. Everything else is covered in `G5_Manual.pdf`, which describes the original G5. Its installation chapter does not apply here.
 
## Known limitations
 
- Made for the C172 NG Analog only. The mounting positions won't suit other aircraft.
- Copies can't show their own page or have their own baro setting.
- G5s can be moved but not tilted.
- Knobs and buttons can't be clicked in VR. Use the commands instead.
- Under strong camera shake, clicks on the knob may miss. Key bindings always work.
- X-Plane doesn't yet fully apply cockpit lighting to objects added by plugins, so the bezels may look slightly different from the panel around them.
 
## Troubleshooting
 
**No "Garmin G5" in the Plugins menu.** Check that the XLua file is at `plugins/xlua/win_x64/xlua.xpl` with exactly that name, and that you have X-Plane 12.4.4 or later.
 
**Black screens.** Turn the battery master on and check that the G5 breakers are pushed in. If a G5 was switched off by hand, click its power button.
 
**HDG mode flies the wrong heading.** Wait for the G5s to finish aligning after power-up. If the G5s are hidden, the gyro drifts as normal and you need to realign it yourself.
 
**Something else.** Open an issue and attach `Log.txt` from your main X-Plane 12 folder. Look through it first, since it can contain file paths and your user name.
 
## Uninstall
 
If you used the installer, open it and choose **Remove...**. Otherwise close X-Plane and delete the `plugins` folder from `C172 NG ANALOG`. If you've added other plugins there, delete only `plugins/xlua/scripts/G5`.
 
## How it works
 
The G5 models are placed in the cockpit as X-Plane instances fixed to the aircraft's interior, and the live G5 screens are linked to them. Both features are new in X-Plane 12.4.4, which is why older versions won't work.
 
Changes from the original G5:
 
| File | Change |
|---|---|
| `g5_panel.lua` | New: places the G5s, saves positions, keeps the gyro in step |
| `g5_setup.lua` | New: setup window and mouse dragging |
| `g5_breakers.lua`, `3D/G5_breakers.obj`, `3D/G5_breakers.png` | New: circuit breaker plate |
| `3D/G5_panel.obj`, `3D/G5_2_panel.obj` | New: G5 models without the built-in click areas |
| `3D/G5_plate.obj` | New: backing plate that hides the original gauges |
| `G5.lua`, `g5_pick.lua`, `g5_sim.lua` | Edited: panel support, larger click areas, power from the battery master. Edits are marked `panel:`. |
| `config.ini` | Edited: C172 settings |
 
## Credits and license
 
- **Garmin G5 for X-Plane:** Tiezheng Eric Xu, copyright (c) 2026 Laminar Research. This mod is a modified version, distributed under the same [X-Plane Add-on License 1.0](plugins/xlua/scripts/G5/LICENSE). You may use, change and share it, but only with X-Plane.
- **XLua 2.0.1** (`win_x64/xlua.xpl`, `init.lua`, `include/`): copyright Laminar Research, [MIT/X11 license](plugins/xlua/XLua_LICENSE.txt).
- **Raster fonts:** derived from Noto, [SIL Open Font License 1.1](plugins/xlua/scripts/G5/Textures/RFont/LICENSE-OFL-1.1.txt).
 
This project is not affiliated with or endorsed by Garmin, Laminar Research or Airfoillabs. Garmin and G5 are trademarks of Garmin Ltd. or its subsidiaries. No Airfoillabs files are included; you need your own copy of the aircraft.
 
For flight simulation only. Not for real-world navigation.
 

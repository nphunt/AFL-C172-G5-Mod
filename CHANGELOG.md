# Changelog

## v1.1.1

### Added

- Support for swapping G5s with the GI 275 mod. The separate `g5_panel.lua` from its `G5 update` folder is no longer needed.

Only `g5_panel.lua` changed since v1.1.0.

## v1.1.0

### Added

- Circuit breaker plate at the lower left of the panel, with a working breaker for each G5. Click a breaker to pull it or push it in.
- Pulling a breaker cuts aircraft power to that G5 only. On the ground it counts down and shuts off; in the air it runs on its battery.
- The HSI's breaker also feeds the magnetometer, so pulling it removes magnetic heading from both G5s.
- Breaker checkboxes in the setup window. The breaker plate can be moved like the G5s.
- Commands `laminar/g5/breaker_toggle` and `laminar/g5_2/breaker_toggle`.

### Changed

- `config.ini` has new values for `unit2_power_bus` and `magnetometer_bus`, which the breakers need. If you edited your old `config.ini`, copy your changes into the new file instead of keeping the old one.

## v1.0.0 (2026-12-23)

- First release.

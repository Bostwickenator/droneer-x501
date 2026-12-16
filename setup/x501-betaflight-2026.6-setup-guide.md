# Droneer X501 (`DRONEERH743DUAL`) — Complete Betaflight 2026.6.2 Stock Reference Setup Guide

This guide documents every step, configuration choice, firmware migration adjustment, and hardware fix used to upgrade a **Droneer X501** (`DRONEERH743DUAL` / `H743_DUAL_(V1)` flight controller + `BL32-65A` 4-in-1 ESC) from its factory **Betaflight `4.5.3`** configuration to **Betaflight `2026.6.2`** while preserving Droneer's stock tune, rates, filters, LEDs, ESC telemetry, failsafe/GPS Rescue, AUX modes, and HD OSD layout as faithfully as possible.

> **Repository Branch Layout**
> - **`main`** holds this clean **Droneer stock reference setup on `2026.6.2`** ([`config/diff_all.txt`](../config/diff_all.txt) / [`config/dump_all.txt`](../config/dump_all.txt)), plus the original factory `4.5.3` snapshot in the initial Git commit (`495e073`).
> - Personal overrides (custom switch mappings, custom HD OSD layouts, `trust_mag`, etc.) live on separate feature branches (e.g. `alex-setup`) branched off `main`, so anyone can reuse `main` as a clean `2026.6.2` factory-equivalent starting point.

For deep-dive board pinouts and photos, see [hardware/README.md](../hardware/README.md) ([H743 Dual FC](../hardware/h743-dual-fc/README.md) & [BL32 65A ESC](../hardware/bl32-65a-esc/README.md)). For the standalone GPS/compass wiring & `I2C2` troubleshooting sheet, see [droneer-h743-dual-gps-compass-guide.md](droneer-h743-dual-gps-compass-guide.md).

---

## Why Upgrade from Factory `4.5.3` to `2026.6.2`?

The X501 ships with Betaflight `4.5.3` (`MSP API 1.46`), which works out of the box for basic flying but has several limitations:

1. **No Magnetometer Support Compiled In:** Factory `4.5.3` does **not** include `USE_MAG` in its Cloud Build — enabling a compass in Betaflight Configurator has no effect and none of the `mag_*` CLI settings exist.
2. **No Native `ALTITUDE_HOLD` / `POSITION_HOLD`:** Betaflight `2025.12` / `2026.6` adds modular Altitude Hold and Position Hold, which pair naturally with this board's onboard `DPS310` barometer, M10 GPS, and external compass.
3. **Modern Compass Driver Support (`QMC5883P` & `QMC5883L`):** `2026.6.2` supports both `QMC5883L` (`0x0D`) and newer `QMC5883P` (`0x2C`) compasses natively.
4. **Improved D-Max, Feedforward, & Battery Profiles:** `2026.6.2` separates base D (`d_*`) from peak D (`d_max_*`), refines stick-driven D-Max (`d_max_gain = 0` / `d_max_advance = 35`), improves feedforward smoothing, and introduces per-battery profiles (`battery_profile 0..2`).
5. **Native Framed CLI / Tooling Support:** `2026.6.2` (`MSP API 1.48`) supports Betaflight's framed non-interactive CLI, allowing full native `betaflight-cli` inspection and automated Git drift checks.

> **Do Not Blindly Paste a `4.5.3` `diff all` into `2026.6.2`!**
> Several critical settings were renamed, inverted, or moved between `4.5.3` and `2026.6.2` — most dangerously **`d_min_*` → `d_*` and `d_*` → `d_max_*`** (pasting `4.5.3` `d_pitch = 45` verbatim into `2026.6.2` raises baseline pitch D by +36%!). Every migration mapping is explained step-by-step below.

---

## 1. Hardware Baseline

| Subsystem | Verified Hardware (`H743_DUAL_(V1)`) |
| --- | --- |
| **Flight Controller** | Droneer H743 Dual (`STM32H743VIH6`, `480 MHz`, 2 MB flash, target `DRONEERH743DUAL`) |
| **Gyros / Accel** | Dual `ICM42688P` on SPI (`SPI1` `A15` & `SPI4` `E03`, both locked DMA) |
| **Barometer** | `DPS310` on `I2C1` (`B08` SCL / `B09` SDA) |
| **Blackbox Flash** | `32 MB` (256 Mbit) `Winbond W25Q256JVEQ` (`FLASH_CS 1 A08`) |
| **4-in-1 ESC** | Droneer `BL32-65A` (`ESC_2-8S_[V1]`, BLHeli_32 `32.10`, `0.25 mΩ` shunt, 8-pin straight-through plug) |
| **GNSS + Compass** | Compatible aftermarket M10 + compass module — verified with **AERO SELFIE `FK-A3`** (`UBLOX-M10050` + `QMC5883L` / `DA5883`) on bottom-left 6-pin plug |
| **Digital VTX / RX** | HD VTX (`UART4` MSP DisplayPort, `10V` BEC) + `SBUS` receiver on `UART2` *(or `CRSF`/ELRS on top 4-pin `UART2` plug)* |
| **LED Strip** | 5× addressable WS2812 LEDs on `LED_STRIP 1` (`A00`) |

---

## 2. Betaflight `2026.6.2` Cloud Build Options

The `STM32H743` has **2 MB of flash**, so there is no need to strip features to save space. Here is what factory `4.5.3` compiled in vs. what we selected for `2026.6.2`:

| Firmware Flasher Section | Factory `4.5.3` Build | `2026.6.2` Stock Reference Build | Why |
| --- | --- | --- | --- |
| **Board / Target** | `DRONEERH743DUAL` | `DRONEERH743DUAL` | Official Droneer H743 Dual target (`DRNR`) |
| **Firmware Version** | `4.5.3` | **`2026.6.2`** | Current release with `USE_MAG` + `ALTITUDE_HOLD`/`POSITION_HOLD` |
| **Radio Protocol** | `CRSF`, `SBUS` | **`SBUS`** *(or `CRSF` if using ELRS/Crossfire!)* | Our build uses DJI `SBUS` on `UART2`; **if you fly ELRS/Crossfire, select `CRSF` instead (or in addition to `SBUS`)** |
| **Motor Protocol** | `DSHOT`, `PWM_OUTPUT` | **`DSHOT`**, `PWM_OUTPUT` | Required for bidirectional `DSHOT600` (`PWM_OUTPUT` optional for servos) |
| **OSD** | `OSD (HD)` | **`OSD (HD)`** | MSP DisplayPort over `UART4` *(Note: the board physically populates an `AT7456E` chip on top — choose `OSD (SD)` instead if flying analog)* |
| **Other Options — Required** | `GPS`, `LED_STRIP`, `PINIO` | **`GPS`**, **`MAG`**, **`PINIO`**, **`LED_STRIP`** | `MAG` is the key addition; **`PINIO` is critical** because the board defines `PINIO 1` (`A02`, `pinio_config = 129`) and `PINIO 2` (`A03`) for power/camera switching |
| **Other Options — Recommended** | *(not available in 4.5)* | **`ALTITUDE_HOLD`**, **`POSITION_HOLD`** | Takes advantage of the onboard `DPS310` baro your own GPS + compass |
| **Other Options — Optional** | `ACRO_TRAINER`, `CAMERA_CONTROL`, `VTX` | `ACRO_TRAINER`, `CAMERA_CONTROL`, `VTX` | Kept from factory build; harmless on 2 MB H743 flash (`CAMERA_CONTROL 1` is on `A01`) |

### Two Common Cloud Build Traps to Avoid
- **`ESC_SENSOR` is NOT a Cloud Build checkbox:** Serial ESC telemetry (`feature ESC_SENSOR` on `UART5`) is compiled in **by default** — you don't need to search for it in the flasher.
- **Do NOT confuse `ESC Serial (SK) inc. 4way` with `ESC_SENSOR`:** `ESC Serial (SK) inc. 4way` (`USE_ESCSERIAL`) is for legacy **SimonK (`SK`)** 1-wire bootloaders. Modern BLHeli_32 / BLHeli_S / Bluejay / AM32 passthrough and serial ESC telemetry work without it; leave it unchecked.
- **Always flash with Full Chip Erase** and apply **Custom Defaults** (`DRONEERH743DUAL`) when prompted after flashing `2026.6.2`.

---

## 3. UARTs, Dual Gyro, GPS, & Magnetometer Hardware Setup

### 3.1 UART Map (`serial` Syntax Change in `2026.6`)
Betaflight `2026.6` uses named ports (`serial UART5`, `serial UART6`) instead of `4.5.3`'s zero-indexed numbers (`serial 4`, `serial 5`).

| Port | `4.5.3` CLI Name | `2026.6.2` CLI Name | Function Bitmask | Baud | Purpose on X501 |
| --- | --- | --- | --- | --- | --- |
| `VCP` | `serial 20` | `serial VCP` | `1` (MSP) | `115200` | USB-C Configurator |
| `UART1` | `serial 0` | `serial UART1` | `0` (unused) | — | Spare (`A09`/`B07` solder pads) |
| `UART2` | `serial 1` | `serial UART2` | `64` (Serial RX) | `115200` | `SBUS` (DJI 6-pin plug) or `CRSF` (top 4-pin plug) |
| `UART3` | `serial 2` | `serial UART3` | `0` (unused) | — | Spare (`D08`/`D09` solder pads) |
| `UART4` | `serial 3` | `serial UART4` | `131073` (MSP + DisplayPort) | `115200` | HD OSD (DJI 6-pin plug `T4`/`R4`) |
| **`UART5`** | `serial 4` | **`serial UART5`** | **`1024` (`ESC_SENSOR`)** | `115200` | ESC serial telemetry (`TELE` → `R` / `D02` on 8-pin ESC plug) |
| **`UART6`** | `serial 5` | **`serial UART6`** | **`2` (GPS)** | **`115200`** *(upgraded from `57600`)* | M10 GNSS module (bottom-left 6-pin plug `R6`/`T6`) |

### 3.2 Dual Gyro Migration (`gyro_to_use` → `gyro_enabled_bitmask`)
Factory `4.5.3` used both `ICM42688P` gyros via `set gyro_to_use = BOTH`. In `2026.6.2`, this parameter was replaced by:

```text
set gyro_enabled_bitmask = 3
set gyro_2_enabled = ON
```

Verify in `status` that both gyros show `enabled locked dma`:
```text
GYRO: (1) ICM42688P enabled locked dma, (2) ICM42688P enabled locked dma
```

### 3.3 GPS Setup (`UART6` at `115200` Baud)
Factory `DRONEERH743DUAL` defaults `UART6` GPS baud to `57600` (`gps_auto_baud = OFF`). At `57600`, an M10 streaming 10 Hz multi-constellation navigation plus `UBX-NAV-SAT` can drop detailed satellite packets, leaving the **GPS Signal Strength** bars blank in Betaflight Configurator even when the GPS has a 3D lock (1 Hz blue PPS LED).

Setting `UART6` to **`115200` baud** fixed live per-satellite signal strength reporting immediately:

```text
feature GPS
serial UART6 2 115200 115200 0 115200
set gps_provider = UBLOX
set gps_auto_config = ON
set gps_sbas_mode = AUTO
set gps_ublox_use_galileo = ON
```

### 3.4 Magnetometer `I2C2` (`PB10`/`PB11`) Target Bug Fix
The official `DRONEERH743DUAL` Betaflight target defines `I2C4` (`PD12`/`PD13`) and sets `mag_i2c_device = 4`. On the physical `H743_DUAL_(V1)` board, probing `I2C4` (or `I2C1`) fails all 11 compass probes (`I2C=1 (11 errors)`).

The 6-pin bottom-left GPS connector (`4V5 | G | R6 | T6 | SDA | SCL`) is actually wired to **`I2C2` (`PB10` = SCL, `PB11` = SDA)**:

```text
resource I2C_SCL 2 B10
resource I2C_SDA 2 B11
set i2c2_clockspeed_khz = 400
set mag_i2c_device = 2
set mag_hardware = AUTO
```

- **Why `400 kHz`?**safer over a 6-pin JST wire harness than Betaflight's `800 kHz` default.
- **Cable warning:** The supplied Droneer GPS cable already crosses the reversed pin pairs between the FC (`4V5 G R6 T6 SDA SCL`) and modules like the `FK-A3` (`GND 5V Rx Tx SCL SDA`). Always verify `SDA → SDA` and `SCL → SCL` continuity before re-pinning!

---

## 4. Motors, Bidirectional DShot, ESC Telemetry, & Power Meters

### 4.1 Motors & Bidirectional DShot
Preserved directly from factory `4.5.3`:

```text
set motor_pwm_protocol = DSHOT600
set dshot_bidir = ON
set motor_poles = 14
set yaw_motors_reversed = ON
```

> **Safety Warning — `yaw_motors_reversed = ON` (Props-Out):**
> Fresh Betaflight defaults reset `yaw_motors_reversed` to `OFF` (props-in). Always restore `yaw_motors_reversed = ON` and verify all 4 motor spin directions **with props removed** in the Motors tab before your first flight!

### 4.2 Dedicated Serial ESC Telemetry (`UART5`) vs. Extended DShot Telemetry (`dshot_edt`)
The `H743_DUAL_(V1)` and `BL32-65A` connect via a straight-through 8-pin cable (`4 3 2 1 R C G V` ↔ `S4 S3 S2 S1 TELE CUR GND VCC`), where pin 5 carries the BLHeli_32 serial telemetry wire (`TELE` → `UART5 RX` / `D02`):

```text
feature ESC_SENSOR
serial UART5 1024 115200 57600 0 115200
set esc_sensor_halfduplex = OFF
set dshot_edt = OFF
```

- **`feature ESC_SENSOR` + `UART5`** pulls individual ESC **temperature, voltage, current, consumption, and eRPM** over pin 5 (`TELE`).
- **`dshot_bidir = ON`** pulls fast per-motor **eRPM** over motor signal wires `1–4` for RPM filtering.
- **`dshot_edt = OFF` (intentional):** Extended DShot Telemetry (`dshot_edt`) is left `OFF` because it is an alternative for builds *without* a dedicated `TELE` wire and can conflict with serial `ESC_SENSOR` on `UART5`.

### 4.3 Voltmeter, Ammeter, & Battery Profile Verification
We cross-checked every power-meter parameter against both the `4.5.3` factory dump and the `BL32-65A`'s physical **`0.25 mΩ` (`0m25`) shunt resistor**. All `DRONEERH743DUAL` ADC calibration defaults match `4.5.3` identically:

| Setting | `4.5.3` Factory | `2026.6.2` Verified | Location in `2026.6.2` |
| --- | --- | --- | --- |
| `battery_meter` | `ADC` (`C00`) | `ADC` | `master` |
| `current_meter` | `ADC` (`C01`) | `ADC` | `master` |
| `vbat_scale` / `vbat_divider` / `vbat_multiplier` | `110` / `10` / `1` | `110` / `10` / `1` | `master` |
| `ibata_scale` / `ibata_offset` | `400` / `0` | `400` / `0` | `master` |
| `vbat_min / warning / full / max_cell_voltage` | `330 / 350 / 410 / 430` | `330 / 350 / 410 / 430` | Moved to **`battery_profile 0`** |

*(With `battery_meter = ADC` and `current_meter = ADC`, main pack voltage/current come from the FC's `V`/`C` ADC pins just like factory `4.5.3`, while `ESC_SENSOR` continues pulling ESC temp/RPM/voltage/current in the background for OSD and Blackbox.)*

---

## 5. Filter Decisions (Preserved vs. Modernized)

Droneer's factory `4.5.3` tune disabled the simplified gyro filter slider to run slightly heavier dynamic gyro LPF1 filtering (`180–450 Hz` vs. default `250–500 Hz`), paired with bidirectional DShot RPM filtering (`3` harmonics, `Q = 500`, `min = 100 Hz`) and default D-term filtering.

| Filter Setting | `4.5.3` Factory | `2026.6.2` Default | Stock `2026.6.2` Choice | Rationale |
| --- | --- | --- | --- | --- |
| `simplified_gyro_filter` | `OFF` | `ON` | **`OFF`** | Required to keep Droneer's custom `180–450 Hz` gyro LPF1 range |
| `gyro_lpf1_dyn_min_hz` | **`180`** | `250` | **`180`** | Preserved exact Droneer factory gyro noise floor |
| `gyro_lpf1_dyn_max_hz` | **`450`** | `500` | **`450`** | Preserved exact Droneer factory upper dynamic cutoff |
| `gyro_lpf2_static_hz` / `type` | `500` / `PT1` | `500` / `PT1` | `500` / `PT1` | Unchanged default |
| `dshot_bidir` + RPM Filter | `ON` (`3` harm, `Q=500`, `100 Hz`) | `OFF` | **`ON`** (defaults) | Essential for clean 5" gyro filtering & cool motors |
| `dyn_notch_q` | **`500`** | `500` (with bidir) | **`500`** | Narrow high-Q dynamic notch paired with RPM filter |
| `dyn_notch_count` | `3` | **`1`** (with bidir) | **`1`** *(modernized)* | With RPM filtering active, `1` high-Q (`500`) dynamic notch is Betaflight's recommended standard for frame resonance with less phase delay. *(Set `dyn_notch_count = 3` if you prefer strict `4.5.3` parity — the H743 has plenty of CPU headroom.)* |
| `dyn_notch_min_hz` / `max_hz` | `100` / `600` | `100` / `600` | `100` / `600` | Unchanged default |
| D-term LPF1 (`min`/`max`/`expo`) | `75` / `150` / `5` (`PT1`) | `75` / `150` / `5` (`PT1`) | `75` / `150` / `5` (`PT1`) | Factory `4.5.3` had `simplified_dterm_filter = OFF` but kept exact default frequencies, which match `2026.6.2` 1:1 |
| D-term LPF2 (`static_hz`/`type`) | `150` / `PT1` | `150` / `PT1` | `150` / `PT1` | Unchanged default |

---

## 6. PID Decisions (and the Critical `4.5 → 2026.6` D-Term Rename)

### Critical Warning: D-Term Naming Flipped in `2025.12` / `2026.6`
- In **Betaflight `4.5.3`**: `d_min_roll`/`d_min_pitch` was **base (minimum) D**, and `d_roll`/`d_pitch` was **peak (maximum) D**.
- In **Betaflight `2026.6.2`**: `d_roll`/`d_pitch` is **base (minimum) D**, and `d_max_roll`/`d_max_pitch` is **peak (maximum) D**.

Mapping Droneer's factory pitch D (`d_min_pitch = 33`, `d_pitch = 45`) properly into `2026.6.2` gives **`d_pitch = 33`** and **`d_max_pitch = 45`**.

### Complete PID Comparison (`profile 0`)

| Setting | `4.5.3` Factory | `2026.6.2` Default | Stock `2026.6.2` Choice | Rationale |
| --- | --- | --- | --- | --- |
| `simplified_pids_mode` | `OFF` | `RPY` | **`OFF`** | Prevents sliders from overwriting Droneer's custom pitch gains |
| Roll `P / I / D(base) / D(max) / F` | `45 / 80 / 30 / 40 / 120` | `45 / 80 / 30 / 40 / 120` | `45 / 80 / 30 / 40 / 120` | Already identical to `2026.6.2` defaults |
| Pitch `P / I / D(base) / D(max) / F` | **`48 / 82 / 33 / 45`** `/ 125` | `47 / 84 / 34 / 46 / 125` | **`48 / 82 / 33 / 45`** `/ 125` | Exact Droneer pitch tune preserved with `2026.6` D-term naming |
| Yaw `P / I / D / F` | `45 / 80 / 0 / 120` | `45 / 80 / 0 / 120` | `45 / 80 / 0 / 120` | Already identical |
| `vbat_sag_compensation` | **`100`** | `0` | **`100`** | Preserved full battery voltage sag compensation for consistent feel across the pack |
| `iterm_relax_cutoff` | **`13`** | `15` | **`13`** | Preserved Droneer's slightly lower I-term relax cutoff for cleaner stop/bounceback |
| `feedforward_jitter_factor` | **`8`** | `7` | **`8`** | Preserved Droneer's slightly higher jitter smoothing |
| `d_max_gain` / `d_max_advance` | `37` / `20` *(4.5 default)* | **`0` / `35`** *(2026.6 default)* | **Kept `0` / `35`** *(modernized)* | In `2026.6`, D-Max was decoupled so stick-driven advance (`35`) boosts D on maneuvers without `d_max_gain` amplifying gyro noise. *(Use `37` / `20` if you want strict `4.5.3` gyro-triggered D-Max.)* |
| `feedforward_averaging` / `smooth_factor` | `OFF` / `25` *(4.5 default)* | **`2_POINT` / `65`** *(2026.6 default)* | **Kept `2_POINT` / `65`** *(modernized)* | Cleaner stick derivative filtering on modern RC links. *(Use `OFF` / `25` for strict `4.5.3` parity.)* |
| `tpa_mode` / `tpa_rate` / `tpa_breakpoint` | `D` / `65` / `1350` | `D` / `65` / `1350` | `D` / `65` / `1350` | Unchanged default |

---

## 7. Rates Setup (`rateprofile 0`)

Droneer's factory `4.5.3` rate profile ports **1:1** to `2026.6.2`:

| Setting | Value | Meaning |
| --- | --- | --- |
| `rates_type` | `ACTUAL` | Betaflight default (`ACTUAL` rates) |
| `roll_rc_rate` / `pitch_rc_rate` / `yaw_rc_rate` | **`3`** / **`3`** / **`3`** | **`30 deg/s`** center sensitivity (vs. default `7` = `70 deg/s`) — very smooth around center stick |
| `roll_expo` / `pitch_expo` / `yaw_expo` | **`30`** / **`30`** / **`30`** | `30%` expo curve (vs. default `0`) |
| `roll_srate` / `pitch_srate` / `yaw_srate` | **`67`** / **`67`** / **`67`** | **`670 deg/s`** max rotation speed at full stick deflection |

We preserved this curve verbatim because `ACTUAL 3 / 67 / 0.30` is a gentle, predictable freestyle/cruising curve well suited to a 5" quad right out of the box.

---

## 8. LED Strip Mapping & Custom Colors (`A00`)

The X501 drives **5 addressable WS2812 LEDs** on `LED_STRIP 1` (`A00`, `GRB` order). Droneer's exact factory LED mapping and custom HSV palette slots were preserved verbatim:

```text
feature LED_STRIP

led 0 0,0::CB:15
led 1 1,0::CB:8
led 2 2,0::CB:8
led 3 3,0::CB:8
led 4 4,0::CB:8

color 8 183,78,255
color 15 359,255,0
```

- **Function/Overlay (`::CB:`):** `C` = solid Color function, `B` = Blink overlay (flashes with warnings/visual beacon).
- **`LED 0` at `(0,0)` → `color 15` (`359, 255, 0`):** Value = `0` (dark/off at idle, blinks on overlay).
- **`LEDs 1–4` at `(1,0)–(4,0)` → `color 8` (`183, 78, 255`):** Light cyan / ice-blue (`Hue 183°`, `S = 78`, full brightness `V = 255`).
- *(Note: `ledstrip_visual_beeper` defaulted to `OFF` in `4.5.3` and defaults to `ON` in `2026.6.2`; we kept the `2026.6.2` default `ON`.)*

---

## 9. Factory AUX Modes, Beacon, Failsafe, & GPS Rescue

### 9.1 Stock Droneer AUX Mode Mapping (`main` Reference)

| Slot | CLI Line | Mode | Channel | Range |
| --- | --- | --- | --- | --- |
| `aux 0` | `aux 0 0 2 1800 2100 0 0` | **`ARM`** (ID `0`) | `AUX3` (`2`) | `1800–2100` |
| `aux 1` | `aux 1 1 0 900 2100 0 0` | **`ANGLE`** (ID `1`) | `AUX1` (`0`) | `900–2100` |
| `aux 2` | `aux 2 46 0 1800 2100 0 0` | **`GPS RESCUE`** (ID `46`) | `AUX1` (`0`) | `1800–2100` |
| `aux 3` | `aux 3 13 0 1800 2100 0 0` | **`BEEPER`** (ID `13`) | `AUX1` (`0`) | `1800–2100` |
| `aux 4` | `aux 4 35 0 1800 2100 0 0` | **`FLIP OVER AFTER CRASH`** (ID `35`) | `AUX1` (`0`) | `1800–2100` |

### 9.2 Failsafe, Beacon, & GPS Rescue (`gps_rescue_throttle_hover` → `ap_hover_throttle`)
Every Droneer failsafe and GPS Rescue parameter was preserved, accounting for the **`2026.6` autopilot hover-throttle rename** (`gps_rescue_throttle_hover = 1335` → **`ap_hover_throttle = 1335`**):

```text
beacon RX_SET
rxfail 3 s 1400

set beeper_dshot_beacon_tone = 4
set small_angle = 180
set failsafe_delay = 10
set failsafe_switch_mode = STAGE2
set failsafe_procedure = GPS-RESCUE

set gps_set_home_point_once = ON
set gps_rescue_alt_mode = FIXED_ALT
set gps_rescue_initial_climb = 100
set gps_rescue_return_alt = 120
set ap_hover_throttle = 1335
set gps_rescue_min_sats = 6
set gps_rescue_allow_arming_without_fix = ON
```

> **Note on Droneer's Factory `gps_rescue_initial_climb = 100` & `gps_rescue_return_alt = 120`:**
> Those values are preserved from Droneer's factory `4.5.3` config (`FIXED_ALT`, 100 m initial climb / 120 m return altitude — high for open-area clearance). Adjust them on your personal branch if you fly in areas with lower ceiling restrictions!

---

## 10. Factory HD OSD Layout (`53 × 20` Canvas)

All 10 Droneer factory HD OSD elements (plus Timer 1 = armed time) were preserved on `main`:

| Element | CLI Setting | Value | Decoded `(X, Y)` on `53 × 20` HD Canvas |
| --- | --- | --- | --- |
| GPS Satellites | `osd_gps_sats_pos` | `2048` | `(0, 0)` — Top-left |
| Timer 1 (`osd_tim1 = 2561`) | `osd_tim_1_pos` | `3087` | `(47, 0)` — Top-right |
| GPS Speed | `osd_gps_speed_pos` | `2368` | `(0, 10)` — Mid-left |
| Altitude (variant 1) | `osd_altitude_pos` | `19791` | `(47, 10)` — Mid-right |
| Home Direction | `osd_home_dir_pos` | `2617` | `(25, 17)` — Bottom-center |
| Throttle | `osd_throttle_pos` | `2624` | `(0, 18)` — Bottom-left |
| Home Distance | `osd_home_dist_pos` | `2647` | `(23, 18)` — Bottom-center |
| Pack Voltage (`VBAT`) | `osd_vbat_pos` | `2656` | `(0, 19)` — Bottom-left |
| Warnings (all 3 profiles) | `osd_warnings_pos` | `14964` | `(20, 19)` — Bottom-center |
| Avg Cell Voltage | `osd_avg_cell_voltage_pos` | `3682` | `(34, 19)` — Bottom-right |

---

## 11. Complete Copy-Paste Stock Reference CLI Snippet (`2026.6.2`)

After flashing **Betaflight `2026.6.2`** for **`DRONEERH743DUAL`** (with Full Chip Erase and applying Custom Defaults), paste the block below into the CLI tab.

*(Board-specific `acc_calibration` and location-specific `mag_declination` are intentionally omitted from this shareable block — calibrate your accelerometer and magnetometer, and set your local `mag_declination` afterward!)*

```text
batch start

# --- Magnetometer I2C2 Hardware Fix (H743_DUAL_V1) ---
resource I2C_SCL 2 B10
resource I2C_SDA 2 B11

# --- Features ---
feature GPS
feature LED_STRIP
feature OSD
feature ESC_SENSOR

# --- Serial Ports ---
serial UART5 1024 115200 57600 0 115200
serial UART6 2 115200 115200 0 115200

# --- Beacon & RXFail ---
beacon RX_SET
rxfail 3 s 1400

# --- LEDs & Custom Colors ---
led 0 0,0::CB:15
led 1 1,0::CB:8
led 2 2,0::CB:8
led 3 3,0::CB:8
led 4 4,0::CB:8
color 8 183,78,255
color 15 359,255,0

# --- Stock Droneer AUX Modes ---
aux 0 0 2 1800 2100 0 0
aux 1 1 0 900 2100 0 0
aux 2 46 0 1800 2100 0 0
aux 3 13 0 1800 2100 0 0
aux 4 35 0 1800 2100 0 0

# --- Master Settings (Dual Gyro, Filters, Motors, Mag, GPS, Failsafe, OSD) ---
set craft_name = X501
set gyro_enabled_bitmask = 3
set gyro_2_enabled = ON
set dshot_bidir = ON
set yaw_motors_reversed = ON
set dyn_notch_count = 1
set dyn_notch_q = 500
set simplified_gyro_filter = OFF
set gyro_lpf1_dyn_min_hz = 180
set gyro_lpf1_dyn_max_hz = 450

set mag_i2c_device = 2
set i2c2_clockspeed_khz = 400
set mag_hardware = AUTO

set gps_provider = UBLOX
set gps_auto_config = ON
set gps_sbas_mode = AUTO
set gps_ublox_use_galileo = ON
set gps_set_home_point_once = ON
set gps_rescue_alt_mode = FIXED_ALT
set gps_rescue_initial_climb = 100
set gps_rescue_return_alt = 120
set ap_hover_throttle = 1335
set gps_rescue_min_sats = 6
set gps_rescue_allow_arming_without_fix = ON

set failsafe_delay = 10
set failsafe_switch_mode = STAGE2
set failsafe_procedure = GPS-RESCUE
set beeper_dshot_beacon_tone = 4
set small_angle = 180

set osd_tim1 = 2561
set osd_vbat_pos = 2656
set osd_tim_1_pos = 3087
set osd_throttle_pos = 2624
set osd_gps_speed_pos = 2368
set osd_gps_sats_pos = 2048
set osd_home_dir_pos = 2617
set osd_home_dist_pos = 2647
set osd_altitude_pos = 19791
set osd_warnings_pos = 14964
set osd_avg_cell_voltage_pos = 3682

# --- PID Profile 0 (2026.6 D-Term Naming) ---
profile 0
set simplified_pids_mode = OFF
set vbat_sag_compensation = 100
set iterm_relax_cutoff = 13
set p_pitch = 48
set i_pitch = 82
set d_pitch = 33
set d_max_pitch = 45
set feedforward_jitter_factor = 8

# --- Rate Profile 0 (ACTUAL) ---
rateprofile 0
set roll_rc_rate = 3
set pitch_rc_rate = 3
set yaw_rc_rate = 3
set roll_expo = 30
set pitch_expo = 30
set yaw_expo = 30

batch end
save
```

---

## 12. Verification & Pre-Flight Checklist

1. **Check `status` in CLI after reboot:**
   Confirm zero I²C errors and all sensors active:
   ```text
   DEVICES DETECTED: SPI=2, I2C=2 (0 errors)
   GYRO: (1) ICM42688P enabled locked dma, (2) ICM42688P enabled locked dma
   ACC: ICM42688P
   BARO: DPS310
   MAG: QMC5883L
   GPS: connected, UART6 115200 (set to 115200), configured, version =  M10
   OSD: MSP (53 x 20)
   FLASH: JEDEC ID=0x00ef4019 32M
   CPU: ~23%, cycle time: 125, GYRO rate: 8000
   ```
2. **Calibrate Accelerometer** on a level surface.
3. **Verify & Calibrate Magnetometer:**
   - Check compass alignment (`align_mag`) by pointing the nose N / E / S / W and tilting roll/pitch.
   - Calibrate outdoors away from ferrous metal/magnets.
   - Set your local magnetic declination (`set mag_declination = <deci-degrees>`).
   - Enable `set trust_mag = ON` once verified (required by Betaflight `2026.6` for Position Hold).
4. **Verify Receiver & Modes:** Confirm `serialrx_provider` (`SBUS` or `CRSF`), channel mapping, and all AUX switch ranges in the Receiver & Modes tabs.
5. **Props-Off Motor & Telemetry Check:** With props **off** and a LiPo connected (via smoke stopper on first power-up), verify:
   - All 4 motors spin in the **props-out** (`yaw_motors_reversed = ON`) direction and match motors 1–4.
   - `DSHOT_TELEM` arming disable flag clears and 0% error rate shows in the Motors tab.
   - Battery voltage matches a multimeter (`vbat_scale = 110`).
6. **Commit Your Live Readback to Git:** Run `.\scripts\sync-config.ps1` and commit `config/diff_all.txt` + `config/dump_all.txt` on your personal branch so your flight controller always has a drift-checked recovery point.

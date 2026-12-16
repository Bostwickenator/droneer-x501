# Droneer X501 / X701 (`DRONEERH743DUAL` / `H743_DUAL_V1`) — Betaflight 2026.6.2 GPS & Magnetometer Setup Guide

This guide focuses on the GPS and magnetometer (`I2C2` vs. `I2C4`) findings on the **Droneer X501 / X701** (`DRONEERH743DUAL` / `H743_DUAL_(V1)` flight controller with a compatible aftermarket **AERO SELFIE FK-A3** `UBLOX-M10050` + `QMC5883L` GPS/compass module). For the full end-to-end **Betaflight `2026.6.2` stock setup guide** (Cloud Build options, PIDs, rates, filters, LEDs, ESC telemetry, failsafe/GPS Rescue, and HD OSD), see [x501-betaflight-2026.6-setup-guide.md](x501-betaflight-2026.6-setup-guide.md).

---

## TL;DR — Key Fixes

1. **Magnetometer not detected at all on `DRONEERH743DUAL`:**
   - Factory Betaflight `4.5.3` ships **without `USE_MAG`** compiled in — you must flash a Cloud Build with **Magnetometer (`MAG`)** enabled.
   - Even after flashing with `USE_MAG`, the `DRONEERH743DUAL` Betaflight target maps `mag_i2c_device = 4` (`I2C4` on `PD12`/`PD13`), **but the actual `H743_DUAL_(V1)` hardware routes the 6-pin GPS connector's `SCL`/`SDA` to `I2C2` (`PB10`/`PB11`)**.
   - Remapping `I2C2` to `B10`/`B11` fixes detection immediately with `0` I²C errors:
     ```text
     resource I2C_SCL 2 B10
     resource I2C_SDA 2 B11
     set i2c2_clockspeed_khz = 400
     set mag_i2c_device = 2
     set mag_hardware = QMC5883L
     save
     ```
2. **GPS locked (1 Hz blue LED) but no per-satellite signal info in Betaflight Configurator:**
   - Factory `DRONEERH743DUAL` defaults `UART6` GPS baud to `57600` (`gps_auto_baud = OFF`).
   - Setting **`UART6` GPS baud to `115200`** (with `gps_provider = UBLOX` and `gps_auto_config = ON`) restores live per-satellite signal strength bars in the Betaflight Configurator GPS tab.
3. **Cable pinout trap (`SDA` / `SCL`):**
   - Every adjacent pin pair is reversed between the `H743_DUAL_(V1)` GPS socket and the `FK-A3` GPS module. **The factory-supplied Droneer cable already crosses the pairs** — verify continuity end-to-end before re-pinning!

---

## 1. Flight Controller Overview (`DRONEERH743DUAL` / `H743_DUAL_V1`)

![H743_DUAL_V1 Pinout](../hardware/h743-dual-fc/h743-dual-v1-bottom.png)

| Subsystem | Verified Hardware / Mapping |
| --- | --- |
| MCU | `STM32H743` (`480 MHz`, 2 MB flash) |
| Gyros / Accel | Dual `ICM42688P` on SPI (`GYRO_CS 1 A15`, `GYRO_CS 2 E03`) |
| Barometer | `DPS310` on **`I2C1`** (`B08` SCL / `B09` SDA) |
| External Compass (6-pin GPS plug) | **`I2C2`** (**`B10` SCL / `B11` SDA**) — *target defaults to `I2C4` (`D12`/`D13`), which does not reach the plug* |
| Onboard Flash | `32 MB` SPI Flash (`FLASH_CS 1 A08`) |
| `UART2` (`D05`/`D06`) | Serial RX (ELRS/CRSF or SBUS) |
| `UART4` (`D01`/`D00`) | MSP DisplayPort (HD OSD / VTX) |
| `UART5` (`B06`/`D02`) | ESC Sensor telemetry |
| `UART6` (`C06`/`C07`) | **GPS** (6-pin bottom-left plug) |
| `PINIO` | `PINIO 1` (`A02`), `PINIO 2` (`A03`) |
| `LED_STRIP` | `A00` |

---

## 2. GPS + Compass Wiring (`H743_DUAL_V1` ↔ `FK-A3`)

The **AERO SELFIE FK-A3** uses a **u-blox M10050** GNSS receiver and a **QMC5883L** magnetometer (chip marking `DA5883`, I²C address `0x0D`) on an `SH1.0-6P` connector.

Comparing the silkscreen on both boards shows that **all three adjacent pairs are reversed**:

| Pin | FC `H743_DUAL_(V1)` (bottom-left plug, L → R) | FK-A3 Module (pin 1 → 6) | Required Electrical Connection |
| --- | --- | --- | --- |
| 1 | `4V5` *(USB-powered rail)* | `GND` | FC `4V5` → GPS `5V` (pin 2) |
| 2 | `G` | `5V` | FC `G` → GPS `GND` (pin 1) |
| 3 | `R6` (`RX6`) | `Rx` | FC `R6` → GPS `Tx` (pin 4) |
| 4 | `T6` (`TX6`) | `Tx` | FC `T6` → GPS `Rx` (pin 3) |
| 5 | **`SDA`** | **`SCL`** | FC `SDA` → GPS **`SDA`** (pin 6) |
| 6 | **`SCL`** | **`SDA`** | FC `SCL` → GPS **`SCL`** (pin 5) |

> **Important:**
> - Unlike `TX`/`RX` (which must cross), I²C connects **straight through**: `SDA → SDA` and `SCL → SCL`.
> - The cable supplied with the drone **already swaps the pairs** to match the two boards. Do not swap `SDA`/`SCL` based on silkscreen order alone without checking continuity on your cable first.
> - Because the GPS plug uses the **`4V5`** rail, both the GPS and the compass are powered over USB (no LiPo needed for bench setup).

---

## 3. Recommended Betaflight `2026.6.2` Cloud Build Options

Because the STM32H743 has 2 MB of flash, you can include all needed features cleanly without running out of space:

- **Target:** `DRONEERH743DUAL`
- **Firmware:** `2026.6.2`
- **Radio Protocol:** `CRSF` *(or `SBUS` if using DJI remote — double-check this dropdown so you don't accidentally drop CRSF!)*
- **Motor Protocol:** `DSHOT` *(supports bidirectional DShot600)*
- **OSD:** `OSD (HD)`
- **Other Options:**
  - `GPS` — required
  - `MAG` — required (adds `QMC5883L`, `QMC5883P`, etc.)
  - `PINIO` — keep enabled (`A02`/`A03` power switching)
  - `LED_STRIP` — if using onboard/frame LEDs
  - `ALTITUDE_HOLD` & `POSITION_HOLD` — optional, recommended since the board has baro and you are using this guide to add GPS and compass
- **Notes on ESC options:**
  - `ESC_SENSOR` (UART5 ESC telemetry) is **built in by default** — it is not a separate Cloud Build checkbox.
  - `ESC Serial (SK) inc. 4way` is for legacy **SimonK** 1-wire bootloaders and is **not needed** for BLHeli_S / Bluejay / BLHeli_32 / AM32 ESCs or ESC telemetry.

---

## 4. Enabling the Magnetometer (`I2C2` Fix)

The official `DRONEERH743DUAL` target assigns `I2C4` (`D12`/`D13`) as the magnetometer bus (`mag_i2c_device = 4`). On the `H743_DUAL_(V1)` board, probing `I2C4` or `I2C1` results in `11 errors` (all I²C compass probes NACK).

Remapping **`I2C2`** to **`PB10` (SCL)** and **`PB11` (SDA)** enables the compass on the 6-pin GPS connector:

```text
resource I2C_SCL 2 B10
resource I2C_SDA 2 B11
set i2c2_clockspeed_khz = 400
set mag_i2c_device = 2
set mag_hardware = QMC5883L
save
```

*(If your GPS module uses a different compass IC such as `QMC5883P` or `IST8310`, use `set mag_hardware = AUTO` first, check `status` to see the detected chip name, then set `mag_hardware` explicitly to eliminate boot probe errors.)*

### Verification (`status` in CLI)
After saving and rebooting, run `status` in the Betaflight CLI. You should see **2 I²C devices with 0 errors**:

```text
DEVICES DETECTED: SPI=2, I2C=2 (0 errors)
GYRO: (1) ICM42688P enabled locked dma, (2) ICM42688P enabled locked dma
ACC: ICM42688P
BARO: DPS310
MAG: QMC5883L
GPS: connected, UART6 115200 (set to 115200), configured, version =  M10
```

---

## 5. GPS Configuration (`UART6` at `115200` Baud)

If your GPS module flashes its 1 Hz blue PPS LED (indicating a 3D fix) and connects in Betaflight, but the **GPS Signal Strength** satellite bars stay blank in Betaflight Configurator:

1. In the **Ports** tab, set **`UART6`** → Sensor Input: **`GPS`** at **`115200`** baud (instead of the `57600` default).
2. In the **GPS** tab (or CLI), ensure:
   ```text
   feature GPS
   serial UART6 2 115200 115200 0 115200
   set gps_provider = UBLOX
   set gps_auto_config = ON
   set gps_sbas_mode = AUTO
   set gps_ublox_use_galileo = ON
   save
   ```
3. Power-cycle USB once after saving so Betaflight's `gps_auto_config` cleanly configures the M10 at `115200` baud.

---

## 6. Post-Setup Compass Checklist (`2026.6.2`)

Before using **Position Hold** or compass-assisted heading:

1. **Verify compass alignment (`align_mag`):** Point the quad's nose North, East, South, and West while watching the heading in Betaflight Configurator (and tilt roll/pitch to confirm the heading stays steady without inverting).
2. **Calibrate the magnetometer** outdoors away from metal and magnets.
3. **Set local magnetic declination** (`mag_declination`).
4. **Enable `trust_mag`:** Betaflight `2026.6` defaults `trust_mag = OFF` for safety. Once alignment and calibration are verified, run:
   ```text
   set trust_mag = ON
   save
   ```

---

## TODO — Upstream `betaflight/config` Target Fix

- [ ] Open an issue or PR on [`betaflight/config`](https://github.com/betaflight/config) for `configs/DRNR/DRONEERH743DUAL/config.h` to fix the external magnetometer I²C bus mapping:
  - Replace/add `I2C2` pin definitions (`I2C2_SCL_PIN PB10`, `I2C2_SDA_PIN PB11`) and change `MAG_I2C_INSTANCE` from `I2CDEV_4` (`PD12`/`PD13`) to `I2CDEV_2` (`PB10`/`PB11`).
  - Confirm with Droneer whether `I2C4` (`PD12`/`PD13`) is used by another hardware revision or pad before removing it, and verify whether `UART6` GPS default baud should remain `57600` or move to `115200`.

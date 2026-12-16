# Droneer H743 Dual Flight Controller (`H743_DUAL_(V1)`)

- **Product Page:** <https://shop.droneer.com/products/h743-flight-controller>
- **Board Silkscreen:** `H743_DUAL_(V1)` / `DRONEER`
- **Betaflight Target:** `DRONEERH743DUAL` (Manufacturer ID: `DRNR`)

---

## Board Photos

### Top View
![Droneer H743 Dual V1 — Top View](h743-dual-v1-top.png)

### Bottom View
![Droneer H743 Dual V1 — Bottom View](h743-dual-v1-bottom.png)

### Included Cables & Hardware
![Droneer H743 Dual V1 — Kit Contents](h743-dual-v1-kit.png)

---

## Specifications (Store Listing + Bench-Verified IC Markings)

| Parameter | Specification | Bench Verification Notes |
| --- | --- | --- |
| **MCU** | `STM32H743VIH6` (`480 MHz`, 2 MB flash, TFBGA100) | Confirmed on top silkscreen & Betaflight `status` |
| **IMUs (Dual Gyro/Acc)** | Dual `ICM42688P` (top center, marked `I428P`) | `GYRO_CS 1 A15` / `SPI1`, `GYRO_CS 2 E03` / `SPI4`, both locked DMA |
| **Barometer** | `DPS310` on `I2C1` (`B08`/`B09`) | Live `status` reports `BARO: DPS310` *(store listing mentions MS5611 + SPA06-003; `V1` board populates a `DPS310` + second baro package on bottom)* |
| **Blackbox Flash** | `32 MB` (256 Mbit) SPI Flash | `Winbond W25Q256JVEQ` (`JEDEC ID 0x00ef4019`), `FLASH_CS 1 A08` |
| **Analog OSD IC** | `AT7456E` (`DL01C1F`, top view) | Populated on board; use `OSD (SD)` Cloud Build for analog or `OSD (HD)` for MSP DisplayPort |
| **Input Voltage** | `2S – 8S` LiPo / LiHV | — |
| **BEC Outputs** | `5V @ 3A`, `10V @ 3A` (user-switchable via PINIO), `4V5` (USB-powered rail), `3.3V` LDO | Dual `SCT2632` (`SCT 530`) buck converters (`6R8` inductors) + `AMS1117-3.3` LDO |
| **Status LEDs** | 4 labeled LEDs near USB-C: `MCU`, `3V3`, `5V`, `10V` | Top right edge beside `BOOT` button |
| **UARTs** | 6 hardware UARTs (`UART1`–`UART6`) | See UART map below |
| **PWM / Motor Outputs** | 8 outputs (`M1`–`M8`) | `M1`–`M4` on 8-pin ESC plug & top edge pads; `M5`–`M8` on top edge pads |
| **Camera Switching** | Dual analog camera inputs (`CAM1` plug + `CAM2` pad) + `CC` (Camera Control `A01`) | Switchable via PINIO |
| **Mounting Pattern** | `30.5 × 30.5 mm` (M3 with rubber grommets) | — |

---

## Connector Pinouts (All 6 JST-SH Plugs)

### Bottom Side Connectors
1. **8-Pin ESC Connector (`SH1.0-8P`, top-left, left → right):**
   - `4 | 3 | 2 | 1 | R | C | G | V`
   - Motor 4 (`E14`), Motor 3 (`E13`), Motor 2 (`E11`), Motor 1 (`E09`), `RX5` ESC telemetry (`D02`), Current ADC (`C01`), `GND`, `VBAT` (`C00`)
2. **3-Pin Analog Camera 1 (`SH1.0-3P`, top-right, left → right):**
   - `CAM1 | G | 5V`
3. **6-Pin GPS + Compass (`SH1.0-6P`, bottom-left, left → right):**
   - `4V5 | G | R6 | T6 | SDA | SCL`
   - `4V5` (USB-powered 4.5 V rail), `GND`, `UART6 RX` (`C07`), `UART6 TX` (`C06`), **`I2C2 SDA` (`PB11`)**, **`I2C2 SCL` (`PB10`)**
4. **6-Pin Digital HD VTX / DJI O3 / O4 (`SH1.0-6P`, bottom-right, left → right):**
   - `10V | G | T4 | R4 | G | SBUS`
   - `10V` BEC, `GND`, `UART4 TX` (`D01`), `UART4 RX` (`D00`), `GND`, `SBUS` (`UART2 RX` / `D06`)

### Top Side Connectors
5. **4-Pin Analog VTX (`SH1.0-4P`, bottom-left, left → right):**
   - `+ | G | VTX | T4`
   - Voltage on `+` is selected by the **`5V / 10V` solder jumper** directly above the plug.
6. **4-Pin Serial Receiver (`SH1.0-4P`, bottom-right, left → right):**
   - `4V5 | G | R2 | T2`
   - `4V5` (USB-powered), `GND`, `UART2 RX` (`D06`), `UART2 TX` (`D05`)

---

## Solder Pads Summary (Top Side)

- **Top Edge (2 rows, left → right):**
  - Inner row (Motor/PWM): `1`, `2`, `3`, `4`, `5`, `6`, `7`, `8`
  - Outer row: `GND`, `5V`, `CAM2`, `CC` (`A01`), `RX5` (`D02`), `CURR` (`C01`), `GND`, `VCC`
- **Left Edge (2 columns, top → bottom):**
  - Outer column: `GND`, `5V`, `10V`, `GND`, `GND`, `VCC`, `5V`, `BB-` (`D14` Beeper `-`)
  - Inner column: `TX1` (`A09`), `RX1` (`B07`), `TX3` (`D08`), `RX3` (`D09`), `LED` (`A00`), `GND`, `TX5` (`B06`), `RX5` (`D02`)
- **Bottom Center (2 rows × 4 pads):**
  - Top row: `+`, `G`, `G`, `4V5`
  - Bottom row: `VTX`, `TX4` (`D01`), `RX2` (`D06`), `TX2` (`D05`)

---

## Verified STM32H743 Pin & Bus Map (`DRONEERH743DUAL`)

| Peripheral | TX / SCL / Pin | RX / SDA | Default X501 Use |
| --- | --- | --- | --- |
| `UART1` | `A09` | `B07` | Spare (solder pads, left edge) |
| `UART2` | `D05` | `D06` | Serial RX (`SBUS` via DJI plug, or `CRSF` via top 4-pin plug) |
| `UART3` | `D08` | `D09` | Spare (solder pads, left edge) |
| `UART4` | `D01` | `D00` | MSP DisplayPort HD OSD (DJI 6-pin plug) / SmartAudio (`T4` analog plug) |
| `UART5` | `B06` | `D02` | `ESC_SENSOR` serial telemetry (8-pin ESC plug pin `R`) |
| `UART6` | `C06` | `C07` | GPS (6-pin bottom-left plug) |
| `I2C1` | `B08` (SCL) | `B09` (SDA) | Onboard `DPS310` barometer (`baro_i2c_device = 1`) |
| **`I2C2`** | **`B10` (SCL)** | **`B11` (SDA)** | **External Compass on 6-pin GPS plug** *(must be remapped — see quirk below!)* |
| `I2C4` | `D12` (SCL) | `D13` (SDA) | Target default `mag_i2c_device = 4` *(not connected to GPS plug on `V1`)* |
| `PINIO 1 / 2` | `A02` / `A03` | — | Power / camera switching (`pinio_config = 129,1,1,1`, `pinio_box = 40,41`) |
| `ADC_BATT / CURR` | `C00` / `C01` | — | `vbat_scale = 110`, `vbat_divider = 10`, `ibata_scale = 400`, `ibata_offset = 0` |
| `LED_STRIP` / `BEEPER` | `A00` / `D14` | — | 5× WS2812 LEDs / active buzzer (`BB-`) |

---

## Known Target Quirks & Fixes

1. **External Magnetometer Requires `I2C2` (`PB10`/`PB11`) Remap:**
   The official Betaflight `DRONEERH743DUAL` target sets `mag_i2c_device = 4` (`I2C4` on `PD12`/`PD13`), which results in `11` I²C errors on `H743_DUAL_(V1)`. Remap `I2C2` to enable compass detection on the 6-pin GPS plug with `0` I²C errors:
   ```text
   resource I2C_SCL 2 B10
   resource I2C_SDA 2 B11
   set i2c2_clockspeed_khz = 400
   set mag_i2c_device = 2
   set mag_hardware = QMC5883L
   save
   ```
2. **Keep `PINIO` in Cloud Builds:** Always include `PINIO` in Betaflight Cloud Builds so the `A02`/`A03` power/camera switching rails initialize properly (`pinio_config = 129,1,1,1`).
3. **GPS `UART6` Baud:** Use `115200` baud on `UART6` (with `gps_provider = UBLOX` and `gps_auto_config = ON`) so Betaflight Configurator displays full per-satellite signal strength bars on M10 modules.

See [../../reference/droneer-h743-dual-gps-compass-guide.md](../../reference/droneer-h743-dual-gps-compass-guide.md) for the full GPS + compass troubleshooting walkthrough.

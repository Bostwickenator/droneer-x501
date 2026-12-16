# Droneer BL32 65A 4-in-1 ESC (`ESC_2-8S_[V1]`)

- **Product Page:** <https://shop.droneer.com/products/bl32_65a-esc>
- **Board Silkscreen:** `ESC_2-8S_[V1]` / `BL32-65A` / `Designed by Droneer`

---

## Board Photos

### Top View (Connector & Power Pads)
![Droneer BL32 65A ESC — Top View](bl32-65a-esc-top.png)

### Bottom View (Shunt & Parallel Solder Pads)
![Droneer BL32 65A ESC — Bottom View](bl32-65a-esc-bottom.png)

---

## Specifications

| Parameter | Specification | Notes |
| --- | --- | --- |
| **Continuous Current** | `65A × 4` | — |
| **Burst / Peak Current** | `75A` | — |
| **Battery Input** | `2S – 8S` LiPo / LiHV | Large `+ VCC` / `GND -` pads on left edge (top view) |
| **Firmware** | `BLHeli_32` (`v32.10.0.0`) | Supports Bidirectional DShot600 + dedicated serial ESC telemetry |
| **Protocols** | `DShot600` (and lower DShot / PWM) | Verified running `DSHOT600` with `dshot_bidir = ON` |
| **Current Sense Shunt** | `0.25 mΩ` (`0m25` shunt on bottom PCB) | Works with Betaflight ADC `ibata_scale = 400`, `ibata_offset = 0` |
| **Dimensions** | `43 × 43 × 6.8 mm` | — |
| **Mounting Pattern** | `30.5 × 30.5 mm` | Standard M3 stack mount |
| **Weight** | `~16 g` | — |
| **Included Accessories** | XT60 pigtail + low-ESR capacitor | — |

---

## 8-Pin FC Interconnect Pinout

The top 8-pin `SH1.0` connector (and parallel solder pads on both top and bottom) matches the **Droneer H743 Dual FC** 8-pin ESC socket **straight through (1:1)**:

| Pin (Top → Bottom on ESC Top View) | Top Silkscreen | Bottom Pad Label | Connects to H743 FC (`4 3 2 1 R C G V`) |
| --- | --- | --- | --- |
| 1 | `S4` | `4` | Motor 4 (`E14`) |
| 2 | `S3` | `3` | Motor 3 (`E13`) |
| 3 | `S2` | `2` | Motor 2 (`E11`) |
| 4 | `S1` | `1` | Motor 1 (`E09`) |
| 5 | `TELE` | `T` | `RX5` (`UART5 RX`, `D02`) — Serial ESC Telemetry |
| 6 | `CUR` | `C` | `ADC_CURR 1` (`C01`) — Analog Current Sense |
| 7 | `GND` | `G` | `GND` |
| 8 | `VCC` | `V` | `ADC_BATT 1` (`C00`) — Raw Battery Voltage (`2–8S`) |

---

## Betaflight Configuration Notes (`X501`)

- **Motor Protocol & RPM Filtering:**
  ```text
  set motor_pwm_protocol = DSHOT600
  set dshot_bidir = ON
  set motor_poles = 14
  set yaw_motors_reversed = ON
  ```
- **Dedicated Serial ESC Telemetry (`TELE` → `UART5`):**
  Pulls ESC temperature, voltage, current, consumption, and eRPM over pin `5` (`TELE`):
  ```text
  feature ESC_SENSOR
  serial UART5 1024 115200 57600 0 115200
  set esc_sensor_halfduplex = OFF
  set dshot_edt = OFF
  ```
  *(Leave `dshot_edt = OFF` when using the dedicated `TELE` wire on `UART5` so Extended DShot Telemetry does not conflict with `ESC_SENSOR`.)*
- **Voltage & Current Meter (FC ADC defaults for `DRONEERH743DUAL` + `BL32-65A`):**
  ```text
  set battery_meter = ADC
  set current_meter = ADC
  set vbat_scale = 110
  set vbat_divider = 10
  set vbat_multiplier = 1
  set ibata_scale = 400
  set ibata_offset = 0
  ```
  *(Alternatively, `battery_meter` and/or `current_meter` can be set to `ESC` to source main pack readings from the `UART5` `TELE` wire instead of the FC ADC.)*

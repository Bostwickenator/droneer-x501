# X501 Hardware Reference

Community-verified hardware documentation, pinouts, component markings, and photos for the **Droneer X501** electronics stack (also shared with the **Droneer X701**).

| Component | Model / Silkscreen | Documentation | Source / Spec Sheet |
| --- | --- | --- | --- |
| Flight Controller | Droneer H743 Dual (`H743_DUAL_(V1)` / `DRONEERH743DUAL`) | [h743-dual-fc/README.md](h743-dual-fc/README.md) | [Droneer Store](https://shop.droneer.com/products/h743-flight-controller) |
| 4-in-1 ESC | Droneer BL32 65A 2–8S (`ESC_2-8S_[V1]` / `BL32-65A`) | [bl32-65a-esc/README.md](bl32-65a-esc/README.md) | [Droneer Store](https://shop.droneer.com/products/bl32_65a-esc) |
| GNSS + Compass | Suitable aftermarket part - AERO SELFIE `FK-A3` (`UBLOX-M10050` + `QMC5883L`) | [../reference/droneer-h743-dual-gps-compass-guide.md](../reference/droneer-h743-dual-gps-compass-guide.md) | [../AERO-fk-a3-spec-sheet-en.pdf](../AERO-fk-a3-spec-sheet-en.pdf) |

## Stack Interconnect Quick Reference

The **H743 Dual FC** and **BL32 65A 4-in-1 ESC** connect via a **1:1 straight-through 8-pin `SH1.0` cable**:

| Pin | FC Bottom Plug (`4 3 2 1 R C G V`) | ESC Top Plug (`S4 S3 S2 S1 TELE CUR GND VCC`) | Function / STM32 Pin |
| --- | --- | --- | --- |
| 1 | `4` | `S4` | Motor 4 (`E14`) |
| 2 | `3` | `S3` | Motor 3 (`E13`) |
| 3 | `2` | `S2` | Motor 2 (`E11`) |
| 4 | `1` | `S1` | Motor 1 (`E09`) |
| 5 | `R` | `TELE` (`T`) | ESC Serial Telemetry → `UART5 RX` (`D02`) |
| 6 | `C` | `CUR` (`C`) | Current Sensor ADC → `ADC_CURR 1` (`C01`) |
| 7 | `G` | `GND` (`G`) | Ground |
| 8 | `V` | `VCC` (`V`) | Battery Voltage (2–8S) → `ADC_BATT 1` (`C00`) |

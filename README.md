# 3-Axis Gimbal Stabilizer (Arduino Nano + MPU6050)

A self-stabilizing 3-axis gimbal. An MPU6050 IMU measures the platform's orientation, and three servos turn against the motion on roll, pitch and yaw. The live angles show on a 128×64 OLED, so the system can be monitored without a laptop. The project covers the custom PCB (designed in KiCad, milled in-house on a CNC), the firmware, and a 3D-printed frame.

Final project (UAS) for the Sensor & Actuator lab course (Praktikum Sensor dan Aktuator), Instrumentation and Control Engineering Technology, Universitas Gadjah Mada, June 2026. Team of four (Kelompok 4).

| Assembled, front | Assembled, back | OLED while running |
|---|---|---|
| ![Front](docs/images/assembled-front.jpg) | ![Back](docs/images/assembled-back.jpg) | ![OLED](docs/images/oled-running.jpg) |

## How it works

![Block diagram](docs/images/block-diagram.png)

1. Two 18650 Li-ion cells (7.4 V) feed an adjustable buck converter set to 5 V, which powers the servos, IMU and OLED. The Nano takes the switched battery voltage on VIN.
2. The MPU6050's on-chip **Digital Motion Processor (DMP)** does the sensor fusion and outputs a quaternion. The Nano converts it to yaw, pitch and roll in degrees.
3. The IMU has no magnetometer, so yaw has no absolute reference. For the first 300 readings after power-up the firmware stores the yaw value, then subtracts it from every later reading, so the start position counts as 0°.
4. Each angle (−90° to 90°) is mapped to a servo angle (0° to 180°). Pitch is inverted so the servo moves against the tilt, not with it. The result is clamped to 0–180° before it is written to the servo.
5. Every 50 ms the OLED is refreshed with roll, pitch, yaw and the three servo commands. The refresh doesn't block the control loop.

![Firmware flowchart](docs/images/flowchart.png)

### DMP vs complementary filter

We tried two ways of getting angles from the IMU:

- `DIY_Arduino_Gimbal_Code_-_Based_on__MPU6050_DMP6_Example/` reads the raw accelerometer and gyroscope registers. It runs a complementary filter (96% gyro, 4% accelerometer) after a 200-sample offset calibration. It streams `R:..,P:..,Y:..` over serial for the visualizer. Despite the folder name, this sketch does not use the DMP.
- `ABABILGANTENGGGG/` is the final firmware. It uses the DMP.

The DMP output was noticeably smoother, so the final build uses it.

## Hardware

### Bill of materials

| Qty | Part | Notes |
|---|---|---|
| 1 | Arduino Nano (ATmega328P) | Reads the IMU and drives the servos |
| 3 | MG90S metal-gear micro servo | Yaw, pitch and roll axes (4.8–6 V) |
| 1 | GY-521 MPU6050 module | 3-axis gyro + 3-axis accelerometer, I²C |
| 1 | SSD1306 0.96" OLED, 128×64 | I²C, shares the bus with the IMU |
| 1 | Buck converter module | 6–24 V in, set to 5 V, 3 A |
| 2 | 18650 Li-ion cell | 3.7 V, 2500–3000 mAh, in series |
| 1 | Slide switch | Main power on/off |
| 5 | 3D-printed parts (PLA) | Frame and servo mounts, see `3D Model/` |

### Pin map

| Function | Nano pin (PCB, per schematic) | Pin used by the final firmware |
|---|---|---|
| Servo J3 | D3 | D8 (yaw) |
| Servo J4 | D5 | D9 (pitch) |
| Servo J5 | D7 | D10 (roll) |
| IMU + OLED SDA | A4 | A4 |
| IMU + OLED SCL | A5 | A5 |
| Power in | VIN (switched battery) | — |

> **Note:** the PCB routes the servo signals to D3, D5 and D7, but `ABABILGANTENGGGG.ino` drives D8, D9 and D10 (`PIN_YAW`, `PIN_PITCH`, `PIN_ROLL`). Before flashing a fresh board, make the firmware match the wiring by changing those three `#define`s to 3, 5 and 7.

### Schematic

![Schematic](docs/images/schematic.png)

Full sheet as PDF: [`docs/schematic.pdf`](docs/schematic.pdf).

### PCB

A single-sided board, 46.5 × 49.75 mm. All copper is on the bottom layer, with a ground pour and wide tracks (0.6 mm and 0.8 mm), so it can be milled on a desktop CNC instead of ordered from a fab. The CNC toolpaths were made from the DXF exports in `UAS_NANO/ABABILGANTENG/` (`-B_Cu.dxf` for the copper, `-Edge_Cuts.dxf` for the outline).

| 3D render | Bottom copper |
|---|---|
| ![PCB 3D](docs/images/pcb-3d.jpg) | ![Bottom copper](docs/images/pcb-copper-bottom.jpg) |

| Milled board | Milled board, close-up |
|---|---|
| ![Milled PCB](docs/images/pcb-milled-1.jpg) | ![Milled PCB close-up](docs/images/pcb-milled-2.jpg) |

Videos of the fabrication: [`CNC.mp4`](CNC.mp4) (milling the copper) and [`SOLDERING.mp4`](SOLDERING.mp4) (assembly).

### Mechanical

The frame was designed in Autodesk Inventor and 3D-printed in PLA. Source files are in `3D Model/` (STL and STEP).

![Mechanical parts](docs/images/mechanical-parts.jpg)

## Software

| Path | What it is |
|---|---|
| `ABABILGANTENGGGG/ABABILGANTENGGGG.ino` | **Final firmware**: DMP orientation, yaw zeroing, servo mapping, OLED status |
| `DIY_Arduino_Gimbal_Code_-_Based_on__MPU6050_DMP6_Example/` | Complementary-filter test sketch, streams angles over serial |
| `ABABILGANTENG/ABABILGANTENG.pde` | Processing 3D visualizer: rotating Arduino Nano model, HUD and compass |
| `IMU1/gesture.py` | Python + PyOpenGL visualizer (earlier prototype) |

### Building the firmware

Arduino IDE, board **Arduino Nano** (ATmega328P). Libraries:

- **MPU6050** and **I2Cdev** from [i2cdevlib](https://github.com/jrowberg/i2cdevlib) by Jeff Rowberg, for `MPU6050_6Axis_MotionApps20.h`
- **U8g2** by olikraus. The firmware uses the text-only `U8x8` mode, because the full-buffer OLED libraries didn't fit in the Nano's 2 KB of RAM alongside the DMP and Servo libraries.
- **Servo** (bundled with the Arduino IDE)

At power-up, hold the gimbal level and still. The OLED shows `DMP INIT...` while the IMU offsets are calibrated, then `READY`.

| Init | Ready | Running |
|---|---|---|
| ![DMP init](docs/images/oled-dmp-init.jpg) | ![Ready](docs/images/oled-ready.jpg) | ![Running](docs/images/oled-running.jpg) |

### Visualizer

Open `ABABILGANTENG/ABABILGANTENG.pde` in Processing 4 and set the serial port in `setup()` (it is `COM10` in the file). It accepts either `R:<roll>,P:<pitch>,Y:<yaw>` or `<roll>/<pitch>/<yaw>` lines at 19200 baud. The complementary-filter sketch sends that format. The final firmware only drives the OLED, so to use the visualizer with it, add a `Serial.print` of `ypr` in `loop()`.

## Results and limitations

![Per-axis results](docs/images/axis-results.png)

- **Roll** tracked well. **Yaw** was acceptable. **Pitch** still showed error and drift.
- Likely causes:
  - Gyro integration error that accumulates over time.
  - Imperfect initial offset calibration.
  - Servo vibration disturbing the accelerometer's gravity reference.
- Yaw drifts slowly over time, because the MPU6050 has no magnetometer.
- The MG90S servos have backlash and limited resolution, so there is some jitter.

**Next steps**

- Replace direct angle-to-servo mapping with a PID loop per axis.
- Switch to an IMU with a magnetometer (MPU9250 or BNO055) to fix yaw drift.

## Repository layout

```
ABABILGANTENGGGG/          Final Arduino firmware (DMP)
DIY_Arduino_Gimbal_Code_*/ Complementary-filter test sketch
ABABILGANTENG/             Processing visualizer (+ Arduino Nano 3D model for KiCad)
IMU1/                      Python visualizer prototype
UAS_NANO/ABABILGANTENG/    KiCad project, STEP export, CNC DXF files
3D Model/                  Mechanical parts (STL / STEP)
docs/                      Schematic PDF and README images
CNC.mp4, SOLDERING.mp4     Fabrication videos
```

Open `UAS_NANO/ABABILGANTENG/ABABILGANTENG.kicad_pro` in KiCad 9 or newer. The footprints are embedded in the board file.

## Team

| Member | Role |
|---|---|
| **Mirza Pramiandra Bhirawa** | Software and control: IMU data processing, roll/pitch/yaw angle reading, servo mapping and debugging, PCB design and fabrication, system integration, testing and analysis |
| Ababil Alhakim | Mechanical: gimbal frame and servo mounts, 3D printing, mechanical assembly |
| Arfinsa Maulidya K. I. | Electronics: PCB design and fabrication, soldering and wiring, report and documentation |
| Satrio Aryotejo | Testing and budgeting: performance testing, error fixing, project budget |

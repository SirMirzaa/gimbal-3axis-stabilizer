#include <Wire.h>
#include <Servo.h>
#include <U8g2lib.h>
#include "MPU6050_6Axis_MotionApps20.h"

U8X8_SSD1306_128X64_NONAME_HW_I2C u8x8(U8X8_PIN_NONE);

// === MPU6050 DMP ===
MPU6050 mpu;
bool dmpReady = false;
uint8_t devStatus;
uint8_t fifoBuffer[64];
Quaternion q;
VectorFloat gravity;
float ypr[3];
int j = 0;
float correct;

// === Servo ===
Servo servo0; // Yaw
Servo servo1; // Pitch
Servo servo2; // Roll
#define PIN_YAW   3  // J3 on the PCB
#define PIN_PITCH 5  // J4 on the PCB
#define PIN_ROLL  7  // J5 on the PCB

unsigned long lastOLED = 0;
#define OLED_INTERVAL 50 // Update layar tiap 50ms

// Variabel global untuk merekam posisi servo ke dalam fungsi gambar layar
int sRoll, sPitch, sYaw;

void setup() {
  Serial.begin(19200);
  Wire.begin();
  Wire.setClock(400000); // 400kHz I2C clock. U8g2 sangat stabil di kecepatan ini.

  // Inisialisasi OLED
  u8x8.begin();
  u8x8.setFont(u8x8_font_chroma48medium8_r);

  // Initializing
  u8x8.clear();
  u8x8.setCursor(2, 2);
  u8x8.print("3-AXIS GIMBAL");
  u8x8.setCursor(2, 4);
  u8x8.print("Initializing...");
  delay(1500);

  // Servo netral
  servo0.attach(PIN_YAW);
  servo1.attach(PIN_PITCH);
  servo2.attach(PIN_ROLL);
  servo0.write(90);
  servo1.write(90);
  servo2.write(90);

  // DMP Init
  u8x8.clear();
  u8x8.setCursor(3, 3);
  u8x8.print("DMP INIT...");

  mpu.initialize();
  if (!mpu.testConnection()) {
    Serial.println("MPU6050 gagal!");
    u8x8.clear();
    u8x8.setCursor(1, 2);
    u8x8.print("MPU6050 GAGAL!");
    u8x8.setCursor(1, 4);
    u8x8.print("Cek SDA/SCL!");
    while (1);
  }

  devStatus = mpu.dmpInitialize();

  mpu.setXGyroOffset(0);
  mpu.setYGyroOffset(0);
  mpu.setZGyroOffset(0);
  mpu.setXAccelOffset(0);
  mpu.setYAccelOffset(0);
  mpu.setZAccelOffset(0);

  if (devStatus == 0) {
    mpu.CalibrateAccel(6);
    mpu.CalibrateGyro(6);
    mpu.setDMPEnabled(true);
    dmpReady = true;

    u8x8.clear();
    u8x8.setCursor(5, 3);
    u8x8.print("READY");

  } else {
    Serial.print("DMP Gagal! Error: ");
    Serial.println(devStatus);
    while (1);
  }
}


void loop() {
  if (!dmpReady) return;
  if (!mpu.dmpGetCurrentFIFOPacket(fifoBuffer)) return;

  // Ambil data DMP MPU6050
  mpu.dmpGetQuaternion(&q, fifoBuffer);
  mpu.dmpGetGravity(&gravity, &q);
  mpu.dmpGetYawPitchRoll(ypr, &q, &gravity);

  // Konversi dari radian ke derajat
  ypr[0] = ypr[0] * 180 / M_PI;
  ypr[1] = ypr[1] * 180 / M_PI;
  ypr[2] = ypr[2] * 180 / M_PI;

  // Self-calibration 300 putaran pembacaan untuk Yaw
  if (j <= 300) {
    correct = ypr[0];
    j++;
  } else {
    // Koreksi pembacaan yaw relatif agar dimulai dari 0
    ypr[0] = ypr[0] - correct;

    // Mapping posisi sudut ke putaran servo 
    sYaw   = map(ypr[0], -90, 90, 0, 180);  // Yaw dibalik
    sPitch = map(ypr[1], -90, 90, 180, 0);  // Pitch dibalik
    sRoll  = map(ypr[2], -90, 90, 0, 180);  // Roll dibalik

    sYaw   = constrain(sYaw, 0, 180);
    sPitch = constrain(sPitch, 0, 180);
    sRoll  = constrain(sRoll, 0, 180);

    servo0.write(sYaw);
    servo1.write(sPitch);
    servo2.write(sRoll);

    // Update Layar OLED secara non-blocking
    if (millis() - lastOLED > OLED_INTERVAL) {
      lastOLED = millis();
      drawOLED(); // Panggil fungsi U8g2 picture loop
    }
  }
}

// === FUNGSI MENGGAMBAR LAYAR U8G2 ===
void drawOLED() {
  u8x8.setFont(u8x8_font_chroma48medium8_r);

  // Header baris 0
  u8x8.setCursor(2, 0);
  u8x8.print("3-AXIS GIMBAL");

  // Roll baris 2
  u8x8.setCursor(0, 2);
  u8x8.print("R:");
  u8x8.print(ypr[2], 1);
  u8x8.print("   ");

  // Pitch baris 3
  u8x8.setCursor(0, 3);
  u8x8.print("P:");
  u8x8.print(ypr[1], 1);
  u8x8.print("   ");

  // Yaw baris 4
  u8x8.setCursor(0, 4);
  u8x8.print("Y:");
  u8x8.print(ypr[0], 1);
  u8x8.print("   ");

  // Servo baris 6
  u8x8.setCursor(0, 6);
  u8x8.print("S:");
  u8x8.print(sRoll);
  u8x8.print(" ");
  u8x8.print(sPitch);
  u8x8.print(" ");
  u8x8.print(sYaw);
  u8x8.print("   ");
}
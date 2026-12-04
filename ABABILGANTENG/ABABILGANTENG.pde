import processing.serial.*;

Serial myPort;
String data = "";
float roll, pitch, yaw;
float sRoll, sPitch, sYaw;
float targetRoll, targetPitch, targetYaw;

void setup() {
  size(1280, 720, P3D);
  myPort = new Serial(this, "COM10", 19200);
  myPort.bufferUntil('\n');
}

void draw() {
  background(5, 5, 15);

  // Smoothing halus
  sRoll  += (roll  - sRoll)  * 0.10;
  sPitch += (pitch - sPitch) * 0.10;
  sYaw   += (yaw   - sYaw)   * 0.10;

  drawHUD();
  drawCompass();

  pushMatrix();
  translate(width/2 - 50, height/2 + 40, 0);
  if (!Float.isNaN(sRoll) && !Float.isNaN(sPitch) && !Float.isNaN(sYaw)) {
    rotateZ(radians(sRoll));
    rotateX(radians(sPitch));
    rotateY(radians(-sYaw));
  }
  lights();
  ambientLight(40, 40, 70);
  directionalLight(255, 240, 200, 0.5, 1, 2);
  directionalLight(80, 120, 255, -1, -0.5, -1);
  drawNanoBoard();
  popMatrix();
}

void drawNanoBoard() {
  // === PCB body Arduino Nano (panjang, sempit) ===
  fill(15, 80, 35);
  stroke(20, 160, 60, 80);
  strokeWeight(1);
  box(440, 20, 180);

  // === USB connector ===
  pushMatrix();
  translate(220, -5, 0);
  fill(50, 50, 60);
  stroke(100, 100, 110);
  box(30, 16, 28);
  // Lubang USB
  fill(20, 20, 25);
  noStroke();
  translate(8, 0, 0);
  box(10, 12, 22);
  popMatrix();

  // === Chip ATmega328 ===
  pushMatrix();
  translate(20, -14, 0);
  fill(20, 20, 25);
  stroke(50, 80, 120);
  strokeWeight(0.5);
  box(70, 10, 70);
  // Dot marker chip
  noStroke();
  fill(220, 220, 255);
  translate(-25, -6, -25);
  sphere(4);
  popMatrix();

  // === Chip CH340 (USB to Serial) ===
  pushMatrix();
  translate(160, -14, 50);
  fill(20, 20, 25);
  stroke(50, 80, 120);
  strokeWeight(0.5);
  box(35, 8, 35);
  noStroke();
  fill(220, 220, 255);
  translate(-12, -5, -12);
  sphere(2.5);
  popMatrix();

  // === Crystal ===
  pushMatrix();
  translate(80, -14, -60);
  fill(180, 160, 60);
  noStroke();
  box(20, 8, 10);
  popMatrix();

  // === LED power (merah) ===
  pushMatrix();
  translate(180, -15, -70);
  fill(255, 30, 30, 200);
  noStroke();
  sphere(5);
  // Glow effect
  fill(255, 50, 50, 40);
  sphere(9);
  popMatrix();

  // === LED TX (hijau) ===
  pushMatrix();
  translate(160, -15, -70);
  fill(30, 255, 80, 180);
  noStroke();
  sphere(4);
  fill(50, 255, 100, 30);
  sphere(8);
  popMatrix();

  // === Capacitors ===
  fill(30, 80, 160);
  noStroke();
  int[] cx = {-50, -80, -110, 50, -150};
  int[] cz = {70, -70, 70, -70, 0};
  for (int i = 0; i < cx.length; i++) {
    pushMatrix();
    translate(cx[i], -14, cz[i]);
    box(8, 10, 8);
    fill(200, 200, 210);
    translate(0, -8, 0);
    sphere(2);
    fill(30, 80, 160);
    popMatrix();
  }

  // === Pin header kiri (15 pin) ===
  for (int i = -7; i <= 7; i++) {
    pushMatrix();
    translate(-215, 2, i * 11.5);
    fill(25, 25, 30);
    stroke(50, 50, 60);
    strokeWeight(0.3);
    box(6, 14, 8);
    fill(210, 190, 100);
    noStroke();
    translate(0, 10, 0);
    box(1.5, 14, 1.5);
    popMatrix();
  }

  // === Pin header kanan (15 pin) ===
  for (int i = -7; i <= 7; i++) {
    pushMatrix();
    translate(215, 2, i * 11.5);
    fill(25, 25, 30);
    stroke(50, 50, 60);
    strokeWeight(0.3);
    box(6, 14, 8);
    fill(210, 190, 100);
    noStroke();
    translate(0, 10, 0);
    box(1.5, 14, 1.5);
    popMatrix();
  }

  // === Copper trace lines ===
  stroke(160, 110, 20, 100);
  strokeWeight(1);
  noFill();
  for (int i = -6; i <= 6; i++) {
    line(-200, -11, i*11.5, 150, -11, i*11.5);
  }

  // === Silkscreen ABABIL GANTENG ===
  pushMatrix();
  translate(0, -12, 0);
  rotateX(-HALF_PI);
  noLights();
  textAlign(CENTER, CENTER);

  // Shadow glow
  fill(0, 255, 120, 50);
  textSize(28);
  text("SIR MIRZA", 2, 2);

  // Teks utama
  fill(210, 255, 225);
  textSize(28);
  text("SIR MIRZA", 0, 0);

  // Subtitle
  fill(100, 200, 130, 180);
  textSize(11);
  text("ARDUINO NANO  //  MPU6050  //  GIMBAL v1.0", 0, 36);

  // Border silkscreen
  stroke(60, 180, 90, 140);
  strokeWeight(1);
  noFill();
  rect(-200, -24, 400, 68, 4);

  // Corner marks
  stroke(80, 220, 110, 200);
  strokeWeight(1.5);
  line(-200,-24,-190,-24); line(-200,-24,-200,-14);
  line( 200,-24, 190,-24); line( 200,-24, 200,-14);
  line(-200, 44,-190, 44); line(-200, 44,-200, 34);
  line( 200, 44, 190, 44); line( 200, 44, 200, 34);
  popMatrix();
}

void drawHUD() {
  noLights();

  // Panel background
  fill(0, 0, 0, 180);
  stroke(20, 100, 40);
  strokeWeight(1);
  rect(12, 12, 230, 160, 8);

  // Title
  fill(60, 220, 100);
  textSize(11);
  textAlign(LEFT);
  text("[ SIR MIRZAX IMU ]", 22, 32);

  stroke(20, 80, 40);
  line(22, 38, 230, 38);

  // Roll
  textSize(13);
  fill(255, 80, 80);
  text("ROLL ", 22, 58);
  fill(255);
  text(nf(sRoll, 1, 1) + " deg", 90, 58);
  drawBar(22, 63, 205, 7, sRoll, -90, 90, color(255, 80, 80));

  // Pitch
  fill(80, 255, 80);
  text("PITCH", 22, 92);
  fill(255);
  text(nf(sPitch, 1, 1) + " deg", 90, 92);
  drawBar(22, 97, 205, 7, sPitch, -90, 90, color(80, 255, 80));

  // Yaw
  fill(80, 150, 255);
  text("YAW  ", 22, 126);
  fill(255);
  text(nf(sYaw, 1, 1) + " deg", 90, 126);
  drawBar(22, 131, 205, 7, sYaw, -180, 180, color(80, 150, 255));

  // Status
  stroke(20, 80, 40);
  line(22, 148, 230, 148);
  fill(60, 180, 80);
  textSize(10);
  text("STATUS: CONNECTED  |  19200 BAUD", 22, 162);
}

void drawBar(float x, float y, float w, float h,
             float val, float minV, float maxV, color c) {
  // BG
  fill(20, 20, 30);
  noStroke();
  rect(x, y, w, h, 3);
  // Fill
  float mapped = constrain(map(val, minV, maxV, 0, w), 0, w);
  fill(c);
  rect(x, y, mapped, h, 3);
  // Center line
  stroke(255, 255, 255, 60);
  strokeWeight(0.5);
  line(x + w/2, y, x + w/2, y + h);
}

void drawCompass() {
  // Compass yaw di pojok kanan bawah
  noLights();
  pushMatrix();
  translate(width - 80, height - 80, 0);

  // Circle
  stroke(60, 150, 255, 150);
  strokeWeight(1);
  fill(0, 0, 0, 150);
  ellipse(0, 0, 120, 120);

  // Tick marks
  for (int i = 0; i < 36; i++) {
    float angle = radians(i * 10);
    float len = (i % 9 == 0) ? 12 : 6;
    stroke(60, 150, 255, i % 9 == 0 ? 200 : 80);
    strokeWeight(i % 9 == 0 ? 1.5 : 0.5);
    line(cos(angle)*48, sin(angle)*48,
         cos(angle)*(48-len), sin(angle)*(48-len));
  }

  // N S E W labels
  fill(255); textSize(10); textAlign(CENTER, CENTER);
  text("N", 0, -36);
  text("S", 0,  36);
  text("E", 36,  0);
  text("W",-36,  0);

  // Needle
  rotate(radians(sYaw));
  stroke(255, 60, 60);
  strokeWeight(2);
  fill(255, 60, 60);
  triangle(0, -40, -5, 5, 5, 5);
  fill(100, 100, 120);
  triangle(0, 40, -5, -5, 5, -5);

  // Center dot
  fill(255); noStroke();
  ellipse(0, 0, 8, 8);

  fill(200); textSize(9); textAlign(CENTER, CENTER);
  text(int(sYaw) + "°", 0, 22);
  popMatrix();
}

void serialEvent(Serial myPort) {
  data = myPort.readStringUntil('\n');
  if (data != null) {
    data = trim(data);
    try {
      if (data.startsWith("R:")) {
        String[] parts = split(data, ',');
        float r = float(parts[0].replace("R:", ""));
        float p = float(parts[1].replace("P:", ""));
        float y = float(parts[2].replace("Y:", ""));
        if (!Float.isNaN(r)) roll  = r;
        if (!Float.isNaN(p)) pitch = p;
        if (!Float.isNaN(y)) yaw   = y;
      } else if (data.contains("/")) {
        String[] parts = split(data, '/');
        float r = float(parts[0]);
        float p = float(parts[1]);
        float y = float(parts[2]);
        if (!Float.isNaN(r)) roll  = r;
        if (!Float.isNaN(p)) pitch = p;
        if (!Float.isNaN(y)) yaw   = y;
      }
    } catch (Exception e) {}
  }
}

void keyPressed() {
  if (key == ESC) {
    myPort.stop();
    exit();
  }
}

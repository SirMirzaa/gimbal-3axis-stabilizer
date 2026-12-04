import serial
import pygame
from pygame.locals import *
from OpenGL.GL import *
from OpenGL.GLU import *
import re

# ⚠️ Ganti sesuai port Arduino kamu
SERIAL_PORT = 'COM13'
BAUD_RATE = 19200

ser = serial.Serial(SERIAL_PORT, BAUD_RATE, timeout=1)

roll, pitch, yaw = 0, 0, 0

def draw_box():
    # Kotak 3D representasi MPU6050
    vertices = [
        ( 2, 0.3,  1), (-2, 0.3,  1), (-2,-0.3,  1), ( 2,-0.3,  1),
        ( 2, 0.3, -1), (-2, 0.3, -1), (-2,-0.3, -1), ( 2,-0.3, -1),
    ]
    faces = [
        (0,1,2,3), (4,5,6,7),
        (0,3,7,4), (1,2,6,5),
        (0,1,5,4), (3,2,6,7),
    ]
    colors = [
        (1,0,0), (1,0,0),   # merah
        (0,1,0), (0,1,0),   # hijau
        (0,0,1), (0,0,1),   # biru
    ]

    glBegin(GL_QUADS)
    for i, face in enumerate(faces):
        glColor3fv(colors[i])
        for v in face:
            glVertex3fv(vertices[v])
    glEnd()

    # Garis tepi
    edges = [
        (0,1),(1,2),(2,3),(3,0),
        (4,5),(5,6),(6,7),(7,4),
        (0,4),(1,5),(2,6),(3,7),
    ]
    glColor3f(0, 0, 0)
    glBegin(GL_LINES)
    for e in edges:
        for v in e:
            glVertex3fv(vertices[v])
    glEnd()

def draw_axes():
    glLineWidth(2)
    glBegin(GL_LINES)
    glColor3f(1,0,0); glVertex3f(0,0,0); glVertex3f(3,0,0)  # X merah
    glColor3f(0,1,0); glVertex3f(0,0,0); glVertex3f(0,3,0)  # Y hijau
    glColor3f(0,0,1); glVertex3f(0,0,0); glVertex3f(0,0,3)  # Z biru
    glEnd()

def parse_data(line):
    try:
        m = re.search(r'R:([-\d.]+),P:([-\d.]+),Y:([-\d.]+)', line)
        if m:
            return float(m.group(1)), float(m.group(2)), float(m.group(3))
    except:
        pass
    return None

pygame.init()
screen = pygame.display.set_mode((800, 600), DOUBLEBUF | OPENGL)
pygame.display.set_caption("MPU6050 3D Visualizer")

gluPerspective(45, 800/600, 0.1, 50.0)
glTranslatef(0, 0, -7)
glEnable(GL_DEPTH_TEST)

clock = pygame.time.Clock()

print("Visualizer jalan! Tunggu kalibrasi Arduino selesai...")

while True:
    for event in pygame.event.get():
        if event.type == QUIT:
            ser.close()
            pygame.quit()
            quit()
        if event.type == KEYDOWN and event.key == K_ESCAPE:
            ser.close()
            pygame.quit()
            quit()

    # Baca serial
    if ser.in_waiting:
        try:
            line = ser.readline().decode('utf-8', errors='ignore').strip()
            result = parse_data(line)
            if result:
                roll, pitch, yaw = result
        except:
            pass

    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT)
    glClearColor(0.1, 0.1, 0.1, 1)

    glPushMatrix()
    glRotatef(roll,  1, 0, 0)   # Roll  → rotasi sumbu X
    glRotatef(pitch, 0, 1, 0)   # Pitch → rotasi sumbu Y
    glRotatef(yaw,   0, 0, 1)   # Yaw   → rotasi sumbu Z
    draw_box()
    glPopMatrix()

    draw_axes()

    # Info text
    pygame.display.set_caption(
        f"MPU6050 | Roll: {roll:.1f}°  Pitch: {pitch:.1f}°  Yaw: {yaw:.1f}°"
    )

    pygame.display.flip()
    clock.tick(60)
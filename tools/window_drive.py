"""Pilote la vraie fenetre du jeu Exodia : clics REELS injectes par SendInput
avec mise au premier plan forcee, captures par PrintWindow. Outil de
verification end-to-end — a n'utiliser que sur la machine locale de test.

Usage : python tools/window_drive.py <script_de_commandes>
  click <x> <y>     — clic gauche aux coordonnees de capture (fenetre)
  capture <fichier> — capture la fenetre dans un PNG
  wait <secondes>   — pause
"""
import ctypes
import struct
import sys
import time
import zlib

user32 = ctypes.windll.user32
gdi32 = ctypes.windll.gdi32


def find_window():
    found = []
    EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

    def cb(hwnd, lp):
        if user32.IsWindowVisible(hwnd):
            length = user32.GetWindowTextLengthW(hwnd)
            if length > 0:
                buf = ctypes.create_unicode_buffer(length + 1)
                user32.GetWindowTextW(hwnd, buf, length + 1)
                if "exodia" in buf.value.lower():
                    found.append(hwnd)
        return True

    user32.EnumWindows(EnumWindowsProc(cb), 0)
    return found[0] if found else 0


def force_foreground(hwnd):
    # astuce classique : simuler une touche Alt pour obtenir le droit de
    # voler le focus, puis AttachThreadInput en secours
    user32.keybd_event(0x12, 0, 0, 0)  # VK_MENU down
    user32.keybd_event(0x12, 0, 2, 0)  # VK_MENU up
    time.sleep(0.1)
    user32.ShowWindow(hwnd, 9)  # SW_RESTORE
    user32.SetForegroundWindow(hwnd)
    time.sleep(0.4)
    fg = user32.GetForegroundWindow()
    return fg == hwnd


def click_window_coords(hwnd, x, y):
    # convertit les coordonnees de capture (fenetre complete) en ecran
    class RECT(ctypes.Structure):
        _fields_ = [("left", ctypes.c_long), ("top", ctypes.c_long),
                    ("right", ctypes.c_long), ("bottom", ctypes.c_long)]

    rc = RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(rc))
    sx = rc.left + int(x)
    sy = rc.top + int(y)
    user32.SetCursorPos(sx, sy)
    time.sleep(0.15)
    user32.mouse_event(0x0002, 0, 0, 0, 0)  # LEFTDOWN
    time.sleep(0.06)
    user32.mouse_event(0x0004, 0, 0, 0, 0)  # LEFTUP


def capture(hwnd, path):
    class RECT(ctypes.Structure):
        _fields_ = [("left", ctypes.c_long), ("top", ctypes.c_long),
                    ("right", ctypes.c_long), ("bottom", ctypes.c_long)]

    rc = RECT()
    user32.GetWindowRect(hwnd, ctypes.byref(rc))
    w = rc.right - rc.left
    h = rc.bottom - rc.top
    hdc = user32.GetWindowDC(hwnd)
    memdc = gdi32.CreateCompatibleDC(hdc)
    bmp = gdi32.CreateCompatibleBitmap(hdc, w, h)
    gdi32.SelectObject(memdc, bmp)
    user32.PrintWindow(hwnd, memdc, 2)

    class BMI(ctypes.Structure):
        _fields_ = [("biSize", ctypes.c_uint32), ("biWidth", ctypes.c_int32),
                    ("biHeight", ctypes.c_int32), ("biPlanes", ctypes.c_uint16),
                    ("biBitCount", ctypes.c_uint16), ("biCompression", ctypes.c_uint32),
                    ("biSizeImage", ctypes.c_uint32), ("biXPelsPerMeter", ctypes.c_int32),
                    ("biYPelsPerMeter", ctypes.c_int32), ("biClrUsed", ctypes.c_uint32),
                    ("biClrImportant", ctypes.c_uint32)]

    bmi = BMI()
    bmi.biSize = 40
    bmi.biWidth = w
    bmi.biHeight = -h
    bmi.biPlanes = 1
    bmi.biBitCount = 24
    buf = ctypes.create_string_buffer(w * h * 3)
    gdi32.GetDIBits(memdc, bmp, 0, h, buf, ctypes.byref(bmi), 0)
    rowsize = (w * 3 + 3) & ~3
    raw = b""
    for yy in range(h):
        raw += b"\x00" + buf[yy * rowsize:(yy * rowsize) + w * 3]

    def chunk(tag, data):
        c = tag + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))
    open(path, "wb").write(png)
    gdi32.DeleteObject(bmp)
    gdi32.DeleteDC(memdc)
    user32.ReleaseDC(hwnd, hdc)
    print("capture :", path, w, "x", h)


if __name__ == "__main__":
    hwnd = 0
    for attempt in range(30):
        hwnd = find_window()
        if hwnd:
            break
        time.sleep(1)
    if not hwnd:
        print("ERREUR : fenetre Exodia introuvable")
        sys.exit(1)
    print("fenetre trouvee")
    foreground_ok = force_foreground(hwnd)
    print("focus :", foreground_ok)
    for line in open(sys.argv[1], encoding="utf-8"):
        parts = line.split()
        if not parts or parts[0].startswith("#"):
            continue
        if parts[0] == "click":
            click_window_coords(hwnd, int(parts[1]), int(parts[2]))
            print("clic", parts[1], parts[2])
        elif parts[0] == "capture":
            capture(hwnd, parts[1])
        elif parts[0] == "wait":
            time.sleep(float(parts[1]))
        time.sleep(0.3)
    print("termine")

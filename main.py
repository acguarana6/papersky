"""
main.py - Pico 2 W (MicroPython) + Waveshare 7.5" e-paper.

Settings (Wi-Fi credentials, IMAGE_URL) are read from a .env file on the
Pico's filesystem; see .env.example.

Every REFRESH_SECONDS: connect to Wi-Fi, GET the PNG at IMAGE_URL, decode it
(1-bit threshold) straight into the e-paper frame buffer, refresh the panel
only if the image changed, then put the panel to sleep.

Battery mode: an Adafruit TPL5110 timer powers the Pico every 5 minutes (see
hardware/power-wiring.md). After one update the Pico raises DONE_PIN and the
timer cuts power. RAM is lost between wakes, so the last image hash is kept in
flash (LAST_HASH_FILE). On USB, raising DONE does nothing, so the code falls
back to looping every REFRESH_SECONDS.
"""
import gc
import io
import time

import network
import requests  # on older MicroPython builds use: import urequests as requests
import hashlib
import machine
from machine import Pin

from epd7in5 import EPD_7in5

# ---------------------------------------------------------------- config
def load_env(path=".env"):
    """Parse KEY=VALUE lines from a .env file (MicroPython has no os.environ)."""
    env = {}
    try:
        with open(path) as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                value = value.strip()
                if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                    value = value[1:-1]
                env[key.strip()] = value
    except OSError:
        raise OSError("Missing %s - copy .env.example to .env and upload it" % path)
    return env


_env = load_env()
WIFI_SSID = _env.get("WIFI_SSID", "")
WIFI_PASSWORD = _env.get("WIFI_PASSWORD", "")

# The Pico can't resolve Tailscale (*.ts.net) names - it isn't on your tailnet.
# Use the Mac mini's LAN IP (or a Tailscale subnet router / reachable hostname).
IMAGE_URL = _env["IMAGE_URL"]

REFRESH_SECONDS = 300     # USB fallback loop; on battery the TPL5110 sets the interval
THRESHOLD = 128          # gray level (0-255) at/above which a pixel is white
PWR_PIN = 14             # driver-board panel power pin (same as hello.py)
DONE_PIN = 22            # to TPL5110 DONE: high = "finished, cut my power"
LAST_HASH_FILE = "last_hash.bin"

try:
    import deflate
    def _inflate(data):
        return deflate.DeflateIO(io.BytesIO(data), deflate.ZLIB)
except ImportError:  # CPython / older firmware
    import zlib
    def _inflate(data):
        return io.BytesIO(zlib.decompress(data))


# ---------------------------------------------------------------- wifi
def connect_wifi(timeout_s=30):
    wlan = network.WLAN(network.STA_IF)
    wlan.active(True)
    if not wlan.isconnected():
        wlan.connect(WIFI_SSID, WIFI_PASSWORD)
        t0 = time.time()
        while not wlan.isconnected():
            if time.time() - t0 > timeout_s:
                raise OSError("Wi-Fi connect timed out")
            time.sleep(0.5)
    print("Wi-Fi ok:", wlan.ifconfig()[0])
    return wlan


# ---------------------------------------------------------------- png
def _paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def _read_exact(s, n):
    buf = b""
    while len(buf) < n:
        chunk = s.read(n - len(buf))
        if not chunk:
            raise ValueError("short read")
        buf += chunk
    return buf


def png_to_buffer(png, buf, width, height):
    """Decode PNG bytes into a MONO_HLSB buffer (1 = white). Crops/pads to fit."""
    if png[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")

    pos = 8
    idat = []
    palette = None
    while pos < len(png):
        ln = int.from_bytes(png[pos:pos + 4], "big")
        typ = png[pos + 4:pos + 8]
        body = png[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if typ == b"IHDR":
            w = int.from_bytes(body[0:4], "big")
            h = int.from_bytes(body[4:8], "big")
            depth, ctype, _, _, interlace = body[8], body[9], body[10], body[11], body[12]
            if interlace:
                raise ValueError("interlaced PNG not supported")
            if depth not in (1, 8) or (depth == 1 and ctype not in (0, 3)):
                raise ValueError("unsupported PNG depth/type: %d/%d" % (depth, ctype))
        elif typ == b"PLTE":
            palette = body
        elif typ == b"IDAT":
            idat.append(body)
        elif typ == b"IEND":
            break
    data = b"".join(idat)
    del idat, png
    gc.collect()

    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ctype]
    bpp = max(1, channels * depth // 8)              # bytes per pixel (filter unit)
    stride = (w * channels * depth + 7) // 8
    z = _inflate(data)

    buf[:] = b"\xff" * len(buf)                      # start all white
    row_bytes = width // 8
    prev = bytearray(stride)
    cur = bytearray(stride)

    for y in range(min(h, height)):
        ft = _read_exact(z, 1)[0]
        raw = _read_exact(z, stride)
        if ft == 0:
            cur[:] = raw
        elif ft == 1:
            for i in range(stride):
                cur[i] = (raw[i] + (cur[i - bpp] if i >= bpp else 0)) & 255
        elif ft == 2:
            for i in range(stride):
                cur[i] = (raw[i] + prev[i]) & 255
        elif ft == 3:
            for i in range(stride):
                left = cur[i - bpp] if i >= bpp else 0
                cur[i] = (raw[i] + ((left + prev[i]) >> 1)) & 255
        elif ft == 4:
            for i in range(stride):
                left = cur[i - bpp] if i >= bpp else 0
                ul = prev[i - bpp] if i >= bpp else 0
                cur[i] = (raw[i] + _paeth(left, prev[i], ul)) & 255
        else:
            raise ValueError("bad filter %d" % ft)

        base = y * row_bytes
        for x in range(min(w, width)):
            if depth == 1:
                v = (cur[x >> 3] >> (7 - (x & 7))) & 1
                if ctype == 3 and palette:
                    p = v * 3
                    white = (palette[p] + palette[p + 1] + palette[p + 2]) // 3 >= THRESHOLD
                else:
                    white = v == 1
            else:
                o = x * channels
                if ctype == 0 or ctype == 4:
                    g = cur[o]
                elif ctype == 3:
                    p = cur[o] * 3
                    g = (palette[p] * 30 + palette[p + 1] * 59 + palette[p + 2] * 11) // 100
                else:
                    g = (cur[o] * 30 + cur[o + 1] * 59 + cur[o + 2] * 11) // 100
                white = g >= THRESHOLD
            if not white:
                buf[base + (x >> 3)] &= ~(0x80 >> (x & 7))

        prev, cur = cur, prev


# ---------------------------------------------------------------- display
def show(png_bytes):
    pwr = Pin(PWR_PIN, Pin.OUT)
    pwr.value(1)
    time.sleep_ms(100)
    epd = EPD_7in5()
    try:
        png_to_buffer(png_bytes, epd.buffer_1Gray, epd.width, epd.height)
        epd.display(epd.buffer_1Gray)
    finally:
        epd.sleep()
        pwr.value(0)


# ---------------------------------------------------------------- main loop
def fetch():
    r = requests.get(IMAGE_URL, headers={"accept": "*/*"})
    try:
        if r.status_code != 200:
            raise OSError("HTTP %d" % r.status_code)
        return r.content
    finally:
        r.close()


def read_last_hash():
    try:
        with open(LAST_HASH_FILE, "rb") as f:
            return f.read()
    except OSError:
        return None


def write_last_hash(digest):
    # Only written when the image changes, so flash wear stays low.
    with open(LAST_HASH_FILE, "wb") as f:
        f.write(digest)


def update_once():
    connect_wifi()
    data = fetch()
    digest = hashlib.sha256(data).digest()
    if digest != read_last_hash():
        print("New image (%d bytes), updating screen" % len(data))
        show(data)
        write_last_hash(digest)
    else:
        print("Image unchanged, skipping refresh")
    del data


def main():
    done = Pin(DONE_PIN, Pin.OUT, value=0)
    while True:
        try:
            update_once()
        except Exception as e:
            print("Update failed:", repr(e))
        gc.collect()
        # On battery the TPL5110 cuts power here and nothing below runs.
        done.value(1)
        time.sleep_ms(100)
        done.value(0)
        # Still alive -> powered over USB; keep looping.
        time.sleep(REFRESH_SECONDS)


main()

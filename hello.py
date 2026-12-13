from machine import Pin
import utime
from epd7in5 import EPD_7in5

# 1. Turn on the driver board's panel power (PWR pin)
pwr = Pin(14, Pin.OUT)
pwr.value(1)
utime.sleep_ms(100)        # give the power supply time to settle

# 2. Create the driver: sets up SPI, allocates image buffers,
#    pulses RST, and sends the panel's startup commands
epd = EPD_7in5()

# 3. Clear the panel to white (recommended when waking it)
epd.Clear()

# 4. Draw into the image buffer in RAM (nothing on screen changes yet)
fb = epd.image1Gray
fb.fill(0xFF)                                   # 0xFF = white
fb.rect(10, 10, 780, 460, 0x00)                 # 0x00 = black border
fb.text("hi AJ! -alex", 30, 30, 0x00)
fb.text("Hello from the Pico 2 W", 30, 50, 0x00)
fb.fill_rect(30, 80, 200, 100, 0x00)

# 5. Send the buffer to the panel and refresh
epd.display(epd.buffer_1Gray)

# 6. Put the panel into deep sleep, then cut its power
epd.sleep()
pwr.value(0)
print("Done. The image stays with no power.")

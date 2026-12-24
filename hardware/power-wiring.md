# Battery power: AA cells + TPL5110 timer

![Wiring diagram](power-wiring.svg)

The Pico is fully powered off between updates. An Adafruit TPL5110 timer turns
it on every 5 minutes. `main.py` fetches the image, refreshes the panel only if
it changed, then raises `DONE` (GP22) so the timer cuts power again.

## Parts

| Part | Notes |
|---|---|
| Adafruit TPL5110 breakout (#3435) | VDD range 1.8–5.5 V |
| 1N5817 Schottky diode | DRV → VSYS, stripe toward the Pico. Stops USB back-feeding the AAs. |
| 43 kΩ 1% resistor (optional) | DELAY → GND, ≈5 min (TI table: 42.90 kΩ). Or tune the onboard trim pot. |
| 2× 3×AA holders with leads | Wired in parallel. Swap all 6 cells together. |

## Connections

| From | To |
|---|---|
| AA packs + | TPL5110 VDD |
| AA packs − | TPL5110 GND and Pico GND (pin 38) |
| TPL5110 DRV | 1N5817 anode; cathode (stripe) → Pico VSYS (pin 39) |
| TPL5110 DONE | Pico GP22 (pin 29) |
| TPL5110 DELAY | 43 kΩ to GND (or onboard pot) |

The e-paper HAT signals (GP8–14) are unchanged. Its VCC goes to VSYS (after the diode), so the timer also cuts power to the screen between refreshes.

## Notes

- The timer reads its delay only at power-up. Pull a battery after changing it.
- Cutting the onboard LED trace on the TPL5110 saves a little more power.
- Rough battery life at 5-minute wakes: 3–4 weeks per 3×AA pack, so about 2 months with two packs in parallel. To be confirmed on the real hardware.

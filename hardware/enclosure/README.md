# Enclosure v0.2

The main design is now the 3D Builds model (https://claude.ai/artifact/JbRp55KhurEvVJSDUjX62L).
This OpenSCAD file follows it, so the repo has an editable copy and STLs.

Two printed parts held together by 4× M3×8 countersunk screws:

- `bezel.stl`: front frame and side walls. Print it face down.
- `back.stl`: the back plate. Print it with the outside face down. It has:
  - battery cradles for two 3×AA holders. The holders are measured at 58 × 48.3 × 16 mm, and each pocket is 60 × 50.3 mm (1 mm gap per side). Each pocket is held by four open L-shaped corner brackets, so the wires can leave from any edge.
  - four 10 mm standoffs for the e-Paper driver HAT, with 2.3 mm locating pins on its 58 × 23 mm hole pattern. They clear the 40-pin socket underneath.
  - 4 mm standoffs with pins for the Pico 2 W.
  - corner guides for the TPL5110.
  - 8 magnet pockets (10×3 mm, glued flush).

The outer size is 187 × 132 × 33.2 mm with `wiring = "jumpers"` (the default: Pico with soldered headers and Dupont jumper wires) or 187 × 132 × 25.2 mm with `wiring = "soldered"` (wires soldered straight to the Pico). Either way it needs a bed of at least 190 mm (Bambu A1, P1S or X1C, not an A1 mini). Use PETG, 3 walls and 15% infill. No supports are needed.

## Assembly order

1. Glue the 8 magnets into the pockets on the door side.
2. Tape the battery holders into the cradles.
3. Press the HAT onto its standoffs, socket side down. Tape the timer into its guides.
4. Press the Pico onto its pins, chip side down, with USB toward the top.
5. Wire everything per `../power-wiring.svg` (and `../power-wiring.md`) and test it on the bench.
6. Tape the screen into the bezel, face down, with the ribbon at the bottom edge.
7. Latch the ribbon into the HAT.
8. Close the case with 4 M3 × 8 countersunk screws.

## Changing sizes

Every size marked `MEASURE` in `enclosure.scad` is still an assumption. To change one, edit the value and re-export:

    openscad -D 'part="bezel"' -o bezel.stl enclosure.scad
    openscad -D 'part="back"'  -o back.stl  enclosure.scad

For the thinner soldered-wire version add `-D 'wiring="soldered"'` to both commands.

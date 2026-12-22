# Enclosure v0.1 (assumed dimensions)

Two printed parts held together by 4× M3×8 countersunk screws:

- `bezel.stl`: front frame and side walls. Print it face down.
- `back.stl`: back plate with battery cradles, Pico pegs, guides for the HAT and TPL5110, and 8 magnet pockets (10×3 mm, glued flush). Print it with the outside face down.

The outer size is 187 × 132 × 33.2 mm with `wiring = "jumpers"` (the default: Pico with soldered headers and Dupont jumper wires) or 187 × 132 × 25.2 mm with `wiring = "soldered"` (wires soldered straight to the Pico). Either way it needs a bed of at least 190 mm (Bambu A1, P1S or X1C, not an A1 mini). Use PETG, 3 walls and 15% infill. No supports are needed.

Every size marked `MEASURE` in `enclosure.scad` is an assumption. To change one, edit the value and re-export:

    openscad -D 'part="bezel"' -o bezel.stl enclosure.scad
    openscad -D 'part="back"'  -o back.stl  enclosure.scad

For the thinner soldered-wire version add `-D 'wiring="soldered"'` to both commands.

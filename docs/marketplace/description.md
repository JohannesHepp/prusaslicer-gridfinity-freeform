Gridfinity bins, lids and baseplates in any grid size, generated right on the plate in PrusaSlicer. Make a baseplate that fills your drawer to the millimetre, hollow bins that save filament, and labelled lids that print in a second colour.

[Documentation and source on GitHub](https://github.com/JohannesHepp/prusaslicer-gridfinity-freeform)

## Features

- **Any grid size**: the standard 42 mm or anything from 20 to 100 mm. Bins, lids and baseplates of the same size fit together.
- **Baseplates that fit your drawer**: enter the drawer's inner size in mm. The rest becomes a solid edge or partial cells, aligned left, centred or right.
- **Hollow bottoms**: the feet become a thin shell as thick as the wall, which saves a lot of filament.
- **Lids with labels**: filled or hollow lids drop into a bin's stacking lip. Add raised text in one of ten fonts, as a separate part for a second filament.
- **Your dimensions**: width and depth in grid units, total height in mm, walls from 0.8 to 2 mm, stacking lip on or off.
- **No downloads, no CAD**: every piece is a normal object on the plate, ready to slice.

## How to use

1. Open **Plugins → Gridfinity Freeform** and choose **Box**, **Lid** or **Baseplate**.
2. Set the size and options, then press **Run**.
3. The piece appears on the plate. Slice and print.

## Good to know

- Needs PrusaSlicer 3.0.0-alpha15 or later. For large bins and baseplates (around 10 × 10 units), use 3.0.0-beta1 or later: alpha15 can crash on them.
- The Name field has no effect yet: PrusaSlicer doesn't let plugins name the objects they add.
- Lid labels use fonts that ship with macOS and Windows (Arial, Georgia, Impact and more). A font that isn't installed falls back to PrusaSlicer's default.
- If a setting is invalid, nothing is added. PrusaSlicer shows plugin errors only in the terminal it was started from.

# Gridfinity Freeform

[![Release](https://img.shields.io/github/v/release/JohannesHepp/prusaslicer-gridfinity-freeform?sort=semver)](https://github.com/JohannesHepp/prusaslicer-gridfinity-freeform/releases/latest)
[![Check](https://img.shields.io/github/actions/workflow/status/JohannesHepp/prusaslicer-gridfinity-freeform/check.yml?branch=main&label=check)](https://github.com/JohannesHepp/prusaslicer-gridfinity-freeform/actions/workflows/check.yml)
[![License: MIT](https://img.shields.io/github/license/JohannesHepp/prusaslicer-gridfinity-freeform)](LICENSE)
[![Prusa Plugin Marketplace](https://img.shields.io/badge/Prusa_Plugin_Marketplace-listed-FA6831)](https://plugin-marketplace.prusa3d.com/plugins/de.johanneshepp.gridfinity-freeform)
[![PrusaSlicer 3.0.0-alpha15+](https://img.shields.io/badge/PrusaSlicer-3.0.0--alpha15%2B-FA6831)](https://github.com/prusa3d/PrusaSlicer)
[![Lua 5.4](https://img.shields.io/badge/Lua-5.4-000080?logo=lua&logoColor=white)](https://www.lua.org/manual/5.4/)

Made by [Johannes Hepp](https://johanneshepp.de) · more models on
[Printables](https://www.printables.com/@Johannes_8189)

<a href="https://buymeacoffee.com/johanneshepp"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="50"></a>

A PrusaSlicer 3 plugin (tested with 3.0.0-alpha15 and 3.0.0-beta1) that generates Gridfinity bins, lids and baseplates right on the plate via
**Plugins → Gridfinity Freeform**.

**Install:** get it from the
[Prusa Plugin Marketplace](https://plugin-marketplace.prusa3d.com/plugins/de.johanneshepp.gridfinity-freeform).

For large bins and baseplates (around 10 × 10 units), use PrusaSlicer 3.0.0-beta1 or later: alpha15 can
crash on them, beta1 handles them quickly.

![Gridfinity Freeform: bins, a lid, baseplates and labelled lids generated in PrusaSlicer](docs/images/hero.jpg)

## Box

- **Any grid size**: the standard 42 mm or anything from 20 to 100 mm (e.g. 36 × 36).
- **Hollow bottom**: the feet become a uniform shell (same thickness as the outer wall), saving a lot of filament.
- Stacking lip (checkbox).
- Free total height in mm (minimum depends on the lip: 11.4 mm with the stacking lip, 7 mm without).
- A name field for the generated object, which has no effect yet: PrusaSlicer doesn't let plugins name
  the objects they add.

## Baseplate

- Any grid size from 20 to 100 mm, matching the bins.
- Size in whole grid units, or an **exact total size in mm** (e.g. for a drawer). The rest becomes a solid
  edge (**padding**) or partial cells (**cut**).
- **Align X / Y** place the grid within a custom size: -1 left/front, 0 centred, 1 right/back.
- A custom size needs both totals. If a setting is invalid, nothing is added: PrusaSlicer 3.0.0-alpha15 shows
  plugin errors only in the terminal it was started from.

## Lid

- The bottom of a box without walls or lip: it drops into the stacking lip of a box with the same grid size
  and units.
- **Filled** (7 mm, flat top) or **hollow** (a shell of the chosen wall thickness, open on top).
- **With grid**: a foot per cell, so it also sits on a baseplate. **Without grid**: one foot around the whole
  lid with the same stepped edge.
- Optional **raised text label**, centred on the lid: on the top of a filled lid, or on the floor of a hollow
  lid without grid. Fonts: Arial, Arial Black, Times New Roman, Courier New, Georgia, Verdana, Trebuchet MS,
  Impact, Comic Sans MS, Tahoma (shipped with macOS and Windows; a font that isn't installed silently falls
  back to PrusaSlicer's default). **Bold** thickens any font. Letter height (capital letters) 3–40 mm, text
  height 0.2–5 mm. The text is a separate part, so it can be printed in another filament; bold text is
  the text plus 8 slightly shifted copies (the last 9 volumes of the lid): give all of them the other filament.

## Development

    scripts/test.sh       # Python + Lua tests (needs `brew install lua@5.4`; PrusaSlicer embeds Lua 5.4)
    scripts/dev-link.sh   # build STL assets and link the plugin into PrusaSlicer3-dev; then Plugins → Rescan

## License

[MIT](LICENSE)

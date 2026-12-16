# Ultimate Gridfinity Generator

A PrusaSlicer 3 plugin (tested with 3.0.0-alpha15) that generates Gridfinity bins and baseplates right on the plate via
**Plugins → Ultimate Gridfinity**.

## Box

- **Any grid size**: the standard 42 mm or anything from 20 to 100 mm (e.g. 36 × 36).
- **Hollow bottom**: the feet become a uniform shell (same thickness as the outer wall), saving a lot of filament.
- Stacking lip (checkbox).
- Free total height in mm (minimum depends on the lip: 11.4 mm with the stacking lip, 7 mm without).
- A name for the generated object.

## Baseplate

- Any grid size from 20 to 100 mm, matching the bins.
- Size in whole grid units, or an **exact total size in mm** (e.g. for a drawer). The rest becomes a solid
  edge (**padding**) or partial cells (**cut**).
- **Align X / Y** place the grid within a custom size: -1 left/front, 0 centred, 1 right/back.
- A custom size needs both totals. If a setting is invalid, nothing is added: PrusaSlicer 3.0.0-alpha15 shows
  plugin errors only in the terminal it was started from.

## Development

    scripts/test.sh       # Python + Lua tests (needs `brew install lua@5.4`; PrusaSlicer embeds Lua 5.4)
    scripts/dev-link.sh   # build STL assets and link the plugin into PrusaSlicer3-dev; then Plugins → Rescan

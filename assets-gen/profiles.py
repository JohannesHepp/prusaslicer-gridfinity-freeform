"""Gridfinity spec constants (mm). Insets are measured inward from the cell/bin outline."""

PITCH = 42.0
BIN_HALF = 20.75          # half of a 42 mm cell outline (42 - 0.5) / 2
BIN_R = 3.75              # outer corner radius
CELL_HALF = 21.0          # half of a full 42 mm grid cell
FOOT_H = 4.75

# Foot outer surface, bottom to top: (inset, z)
FOOT_OUTER = [(2.95, 0.0), (2.15, 0.8), (2.15, 2.6), (0.0, 4.75)]

# Standard stacking lip cross-section (inset, z relative to the wall top). The outer face is at inset 0;
# the inner face mirrors the baseplate profile (1.9 @45, 1.8 vertical, 0.7 @45). A 45-degree support
# runs back to inset 0.8 at z = -1.8 (inside the thinnest wall), so the lip prints without supports.
LIP_STD = [(0.0, -1.8), (0.0, 4.4), (1.9, 2.5), (1.9, 0.7), (2.6, 0.0), (0.8, -1.8)]

RUNS = (42.0, 32.0, 16.0, 8.0, 4.0, 2.0)   # straight-run piece lengths
TUBE_HEIGHTS = (7.0, 2.25)
CORNER_MAX_INSET = 3.7    # corner pieces stop just short of the arc centre; centre cubes cover the rest
FILL_HALF = 0.2           # pocket-fill sides are 0.4 mm thick
FILL_GROW = 0.05          # fills overlap the shell slightly so they fuse
FILL_REACH = 0.3          # fill sides reach this far past the pocket's deepest inset
TRIM_SIZE = BIN_R + 1.0   # corner trim reaches 1 mm beyond the outline
TRIM_HEIGHT = 2.5

THICKNESSES = [round(0.8 + 0.1 * k, 1) for k in range(13)]

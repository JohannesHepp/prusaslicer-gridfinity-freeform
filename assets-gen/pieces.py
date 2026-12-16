"""Gridfinity STL pieces. Every function returns a closed, outward-oriented Mesh.

Whole 42 mm pieces (fast path): foot_solid, hollow_cell (centred on the cell).
Size-independent pieces the plugin assembles around any rounded rectangle: *_corner pieces are
modelled around the arc centre in the x<=0, y<=0 quadrant; *_run pieces run along +x with the
profile inset along +y.
"""
import math

import profiles as P
from polygon import simplify
from sweep import SEG, arc_path, line_path, loft, rounded_rect_ring, sweep

K = math.sqrt(2) - 1   # horizontal growth of a 45-degree face offset by 1 mm


def _bin_rings(points):
    return [rounded_rect_ring(P.BIN_HALF, P.BIN_R, inset, z) for inset, z in points]


def _corner_path():
    return arc_path(P.BIN_R, 180, 270)


def pocket_profile(t):
    """Inner surface of the hollow cell (the foot offset inward by t), rim first, as (inset, z)."""
    z23 = 2.6 + t * K       # upper chamfer meets the vertical band
    z12 = 0.8 + t * K       # vertical band meets the lower chamfer
    pts = [(t * K, P.FOOT_H + t), (2.15 + t, z23)]
    if t < z12:
        pts += [(2.15 + t, z12), (2.95 + t * K, t)]
    else:
        pts.append((2.15 + t, t))
    return pts


# --- whole 42 mm pieces -------------------------------------------------------------------------

def foot_solid():
    return loft(_bin_rings(P.FOOT_OUTER))


def hollow_cell(t):
    rings = _bin_rings(P.FOOT_OUTER)
    rings.append(rounded_rect_ring(P.FRAME_HALF, 0.0, 0.0, P.FOOT_H))
    rings.append(rounded_rect_ring(P.FRAME_HALF, 0.0, 0.0, P.FOOT_H + t))
    rings += _bin_rings(pocket_profile(t))
    return loft(rings)


# --- size-independent feet and shells ----------------------------------------------------------

def foot_profile(close_inset):
    """Solid foot cross-section from the outer surface in to `close_inset`."""
    return P.FOOT_OUTER + [(close_inset, P.FOOT_H), (close_inset, 0.0)]


def foot_corner():
    return sweep(_corner_path(), foot_profile(P.CORNER_MAX_INSET))


def foot_run(length):
    return sweep(line_path(0.0, length), foot_profile(P.CORNER_MAX_INSET + 0.1))


def shell_profile(t, max_inset=None):
    """Hollow-shell cross-section: outer foot surface, frame top, pocket surface, bottom plate edge.

    Runs close just past the pocket's deepest inset. Corner pieces pass max_inset to stay clear of the
    arc centre (the pocket corner gets slightly thicker for t > 1.6).
    """
    pocket = pocket_profile(t)
    close = max_inset if max_inset is not None else max(pocket[-1][0], P.CORNER_MAX_INSET) + 0.1
    pts = P.FOOT_OUTER + [(0.0, P.FOOT_H + t)] + pocket + [(close, t), (close, 0.0)]
    if max_inset is not None:
        pts = [(min(i, max_inset), z) for i, z in pts]
    return simplify(pts)


def shell_corner(t):
    return sweep(_corner_path(), shell_profile(t, P.CORNER_MAX_INSET))


def shell_run(t, length):
    return sweep(line_path(0.0, length), shell_profile(t))


def _corner_ring(size, radius, z):
    """Outline at height z of the square [-size, 0]^2 minus the quarter disc of `radius`."""
    arc = [(radius * math.cos(math.radians(270 - 90.0 * k / SEG)),
            radius * math.sin(math.radians(270 - 90.0 * k / SEG))) for k in range(SEG + 1)]
    return [(x, y, z) for x, y in [(-size, -size), (0.0, -size)] + arc + [(-size, 0.0)]]


def _corner_block(size, height, radius=P.BIN_R):
    """Square [-size, 0]^2 minus the quarter disc of `radius`, from z = 0 to `height`."""
    return loft([_corner_ring(size, radius, 0.0), _corner_ring(size, radius, height)])


def frame_corner(t):
    """Fills the gap outside a cell's rounded corner up to the grid line (hollow frame)."""
    return _corner_block(P.BIN_R + 0.25, t)


def trim_corner():
    """Negative piece: removes anything outside the bin's rounded corner."""
    return _corner_block(P.TRIM_SIZE, P.TRIM_HEIGHT)


# --- walls, lip --------------------------------------------------------------------

def tube(t, h):
    return sweep(_corner_path(), [(0.0, 0.0), (t, 0.0), (t, h), (0.0, h)])


def lip_run(length):
    return sweep(line_path(0.0, length), P.LIP_STD)


def lip_corner():
    return sweep(_corner_path(), P.LIP_STD)


# --- baseplate ---------------------------------------------------------------------

def plate_run(length):
    """Half ridge along the plate's outer edge: outer face at y = 0, inset along +y."""
    return sweep(line_path(0.0, length), P.PLATE_HALF)


def plate_ridge_run(length):
    """Full ridge centred on a grid line at y = 0."""
    return sweep(line_path(0.0, length), P.PLATE_RIDGE)


def plate_corner():
    """Rounded outer corner of the plate."""
    return sweep(arc_path(P.PLATE_R, 180, 270), P.PLATE_HALF)


def plate_inner_corner():
    """Rounded corner of the grid's opening with a square outside, for corners that meet padding."""
    # At the top the opening would touch the square's edges; 0.01 mm less keeps the outline simple.
    return loft([_corner_ring(P.PLATE_R, min(P.PLATE_R - d, P.PLATE_R - 0.01), z) for d, z in P.PLATE_HALF[1:]])


def plate_trim_corner():
    """Negative piece: rounds the plate's corner. PrusaSlicer counts negative volumes in the object's size,
    so it must not reach past the plate."""
    return _corner_block(P.PLATE_R, P.PLATE_H, P.PLATE_R - 0.01)   # 0.01: see plate_inner_corner

"""Solids from rings (loft) and from a 2D profile swept along a path (stdlib only)."""
import math

from meshlib import Mesh
from polygon import triangulate

SEG = 16       # segments per 90-degree corner
MIN_R = 0.01   # smallest corner radius used when an inset consumes the radius


def rounded_rect_ring(half, radius, inset, z, seg=SEG):
    """CCW ring of a centred rounded square (half-size `half`, corner `radius`) shrunk by `inset`."""
    h = half - inset
    r = max(radius - inset, MIN_R)
    c = h - r
    pts = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(seg + 1):
            a = math.radians(a0 + 90.0 * i / seg)
            pts.append((sx * c + r * math.cos(a), sy * c + r * math.sin(a), z))
    return pts


def loft(rings):
    """Closed solid through rings of equal length; the first and last rings are capped."""
    m = Mesh()
    n = len(rings[0])
    for lo, hi in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            m.add_triangle(lo[i], lo[j], hi[j])
            m.add_triangle(lo[i], hi[j], hi[i])
    for ring in (rings[0], rings[-1]):
        m.add_cap(ring, triangulate([(p[0], p[1]) for p in ring]))
    m.orient_outward()
    return m


def arc_path(radius, a0, a1, seg=SEG):
    """Path along a circular arc centred at the origin, from angle a0 to a1 (degrees)."""
    out = []
    for i in range(seg + 1):
        a = math.radians(a0 + (a1 - a0) * i / seg)
        out.append((0.0, 0.0, math.cos(a), math.sin(a), radius))
    return out


def line_path(x0, x1):
    """Straight path along +X; a profile point (inset, z) lands at (x, inset, z)."""
    return [(x0, 0.0, 0.0, -1.0, 0.0), (x1, 0.0, 0.0, -1.0, 0.0)]


def _place(pp, inset, z):
    cx, cy, dx, dy, radius = pp
    r = radius - inset
    return (cx + r * dx, cy + r * dy, z)


def sweep(path, profile):
    """Sweep a closed profile [(inset, z), ...] along an open path; both ends are capped."""
    for pp in path:
        if pp[4] > 0 and any(pp[4] - inset <= 0 for inset, _ in profile):
            raise ValueError("profile inset reaches the arc centre")
    rings = [[_place(pp, inset, z) for inset, z in profile] for pp in path]
    m = Mesh()
    n = len(profile)
    for lo, hi in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            m.add_triangle(lo[i], lo[j], hi[j])
            m.add_triangle(lo[i], hi[j], hi[i])
    tris = triangulate(list(profile))
    m.add_cap(rings[0], tris)
    m.add_cap(rings[-1], tris)
    m.orient_outward()
    return m

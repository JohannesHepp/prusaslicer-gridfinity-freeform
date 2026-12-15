"""2D polygon helpers: signed area, simplification and ear-clipping triangulation (stdlib only)."""

EPS = 1e-12


def signed_area(pts):
    """Shoelace area; positive for counter-clockwise polygons."""
    return 0.5 * sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts)))


def _cross(a, b, c):
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def _inside(p, a, b, c):
    return _cross(a, b, p) >= -EPS and _cross(b, c, p) >= -EPS and _cross(c, a, p) >= -EPS


def simplify(pts, eps=1e-9):
    """Drop consecutive duplicates (including first == last) and collinear middle points."""
    out = []
    for p in pts:
        if not out or abs(p[0] - out[-1][0]) > eps or abs(p[1] - out[-1][1]) > eps:
            out.append(p)
    if len(out) > 1 and abs(out[0][0] - out[-1][0]) <= eps and abs(out[0][1] - out[-1][1]) <= eps:
        out.pop()
    changed = True
    while changed and len(out) > 3:
        changed = False
        for k in range(len(out)):
            if abs(_cross(out[k - 1], out[k], out[(k + 1) % len(out)])) <= eps:
                del out[k]
                changed = True
                break
    return out


def triangulate(pts):
    """Ear-clip a simple polygon without repeated points. Returns index triples (CCW)."""
    idx = list(range(len(pts)))
    if signed_area(pts) < 0:
        idx.reverse()
    tris = []
    while len(idx) > 3:
        for k in range(len(idx)):
            i0, i1, i2 = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            a, b, c = pts[i0], pts[i1], pts[i2]
            if _cross(a, b, c) <= EPS:
                continue
            if any(_inside(pts[j], a, b, c) for j in idx if j not in (i0, i1, i2)):
                continue
            tris.append((i0, i1, i2))
            del idx[k]
            break
        else:
            raise ValueError("polygon is not simple; cannot triangulate")
    tris.append(tuple(idx))
    return tris

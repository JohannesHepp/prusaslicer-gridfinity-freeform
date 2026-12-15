"""Minimal triangle-mesh toolkit (stdlib only): welded vertices, validation, binary STL."""
import math
import struct

WELD_DIGITS = 6


class Mesh:
    def __init__(self):
        self.vertices = []
        self.triangles = []
        self._index = {}

    def vertex(self, p):
        key = tuple(round(c, WELD_DIGITS) + 0.0 for c in p)
        idx = self._index.get(key)
        if idx is None:
            idx = len(self.vertices)
            self.vertices.append(key)
            self._index[key] = idx
        return idx

    def add_triangle(self, a, b, c):
        tri = (self.vertex(a), self.vertex(b), self.vertex(c))
        if len(set(tri)) < 3:
            return None
        self.triangles.append(tri)
        return tri

    def directed_edges(self):
        edges = {}
        for a, b, c in self.triangles:
            for e in ((a, b), (b, c), (c, a)):
                edges[e] = edges.get(e, 0) + 1
        return edges

    def add_cap(self, points3d, tris):
        """Add a planar cap; its winding is chosen to run opposite to the existing boundary edges."""
        existing = self.directed_edges()
        idx = [self.vertex(p) for p in points3d]
        cap = [(idx[a], idx[b], idx[c]) for a, b, c in tris]
        same = opposite = 0
        for a, b, c in cap:
            for e in ((a, b), (b, c), (c, a)):
                same += e in existing
                opposite += (e[1], e[0]) in existing
        if same > opposite:
            cap = [(a, c, b) for a, b, c in cap]
        self.triangles.extend(t for t in cap if len(set(t)) == 3)

    def signed_volume(self):
        v = 0.0
        for a, b, c in self.triangles:
            (ax, ay, az), (bx, by, bz), (cx, cy, cz) = self.vertices[a], self.vertices[b], self.vertices[c]
            v += ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)
        return v / 6.0

    def orient_outward(self):
        if self.signed_volume() < 0:
            self.triangles = [(a, c, b) for a, b, c in self.triangles]

    def is_closed_and_oriented(self):
        """True when every directed edge occurs exactly once and its reverse exactly once."""
        edges = self.directed_edges()
        return bool(edges) and all(n == 1 and edges.get((v, u), 0) == 1 for (u, v), n in edges.items())

    def bounds(self):
        xs, ys, zs = zip(*self.vertices)
        return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))


def _normal(a, b, c):
    u = [b[k] - a[k] for k in range(3)]
    v = [c[k] - a[k] for k in range(3)]
    n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    length = math.sqrt(sum(x * x for x in n)) or 1.0
    return tuple(x / length for x in n)


def write_stl(path, mesh, name="gridfinity"):
    with open(path, "wb") as f:
        f.write(name.encode()[:80].ljust(80, b"\0"))
        f.write(struct.pack("<I", len(mesh.triangles)))
        for a, b, c in mesh.triangles:
            pa, pb, pc = mesh.vertices[a], mesh.vertices[b], mesh.vertices[c]
            f.write(struct.pack("<12fH", *_normal(pa, pb, pc), *pa, *pb, *pc, 0))

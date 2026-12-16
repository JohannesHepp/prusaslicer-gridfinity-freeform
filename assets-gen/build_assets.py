"""Generate every STL piece the plugin loads. Usage: python3 assets-gen/build_assets.py <out_dir>"""
import os
import sys

import pieces
import profiles as P
from meshlib import write_stl


def build_all():
    yield "foot_solid.stl", pieces.foot_solid()
    yield "foot_corner.stl", pieces.foot_corner()
    for length in P.RUNS:
        yield f"foot_run{length:g}.stl", pieces.foot_run(length)
    for t in P.THICKNESSES:
        ts = f"{t:.1f}"
        yield f"cell_hollow_t{ts}.stl", pieces.hollow_cell(t)
        yield f"shell_t{ts}_corner.stl", pieces.shell_corner(t)
        for length in P.RUNS:
            yield f"shell_t{ts}_run{length:g}.stl", pieces.shell_run(t, length)
        yield f"frame_corner_t{ts}.stl", pieces.frame_corner(t)
        for h in P.TUBE_HEIGHTS:
            yield f"tube_t{ts}_h{h:g}.stl", pieces.tube(t, h)
    for length in P.RUNS:
        yield f"lip_std_run{length:g}.stl", pieces.lip_run(length)
    yield "lip_std_corner.stl", pieces.lip_corner()
    yield "trim_corner.stl", pieces.trim_corner()
    for length in P.RUNS:
        yield f"plate_run{length:g}.stl", pieces.plate_run(length)
        yield f"plate_ridge_run{length:g}.stl", pieces.plate_ridge_run(length)
    yield "plate_corner.stl", pieces.plate_corner()
    yield "plate_inner_corner.stl", pieces.plate_inner_corner()
    yield "plate_trim_corner.stl", pieces.plate_trim_corner()


def main(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    count = 0
    for name, mesh in build_all():
        if not mesh.is_closed_and_oriented():
            raise SystemExit(f"{name}: mesh is not closed and consistently oriented")
        write_stl(os.path.join(out_dir, name), mesh, name)
        count += 1
    print(f"wrote {count} STL files to {out_dir}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: build_assets.py <out_dir>")
    main(sys.argv[1])

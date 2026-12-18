-- Baseplate layout: validated settings -> list of part descriptors (see gf_layout_box.lua). Pure data.
-- The plate spans x in [0, W], y in [0, D], z in [0, PLATE_H]. Every grid line is one ridge made of
-- fixed-length runs; crossing ridges form the open cells.
local M = {}

local RIDGE_RUN, EDGE_RUN = "assets/plate_ridge_run%g.stl", "assets/plate_run%g.stl"

function M.build(cfg)
    local S = require("gf_spec")
    local tile = require("gf_tile")
    local X, Y, G, R = cfg.x, cfg.y, cfg.G, S.PLATE_R
    local W, D, padding = X.size, Y.size, cfg.mode == "padding"
    local parts, negatives = {}, {}
    local function add(p)
        p.rot, p.role = p.rot or 0, p.role or "solid"
        local list = p.role == "negative" and negatives or parts
        list[#list + 1] = p
    end
    local function cube(x, y, sx, sy, h, role)
        add{shape = "cube", size = {sx, sy, h}, at = {x, y, 0}, role = role}
    end

    -- Plate corners, counter-clockwise: position, inward direction, rotation, rest on the two sides.
    local SW = {x = 0, y = 0, ix = 1, iy = 1, rot = 0, rx = X.lo, ry = Y.lo}
    local SE = {x = W, y = 0, ix = -1, iy = 1, rot = 90, rx = X.hi, ry = Y.lo}
    local NE = {x = W, y = D, ix = -1, iy = -1, rot = 180, rx = X.hi, ry = Y.hi}
    local NW = {x = 0, y = D, ix = 1, iy = -1, rot = 270, rx = X.lo, ry = Y.hi}
    local function plain(c) return c.rx == 0 and c.ry == 0 end

    local function line(file, length, rot, place)
        for _, s in ipairs(assert(tile.cover(length, S.RUNS))) do
            local x, y = place(s.start)
            add{shape = "stl", file = string.format(file, s.len), at = {x, y, 0}, rot = rot}
        end
    end
    -- Half ridge along the side from corner a to corner b, `rest` mm in from it, making room for rounded
    -- corners.
    local function edge(a, b, length, rest)
        local from, to = plain(a) and R or 0, plain(b) and R or 0
        local dx, dy = (b.x - a.x) / length, (b.y - a.y) / length
        local x0, y0 = a.x - dy * rest, a.y + dx * rest   -- the plate lies to the left of a -> b
        line(EDGE_RUN, length - from - to, a.rot, function(s) return x0 + dx * (from + s), y0 + dy * (from + s) end)
    end
    local function thin(rest) return rest > 0 and rest < S.PLATE_RIDGE_HALF end
    -- A full ridge would stick out of a side closer than half its width. Padding fills that side anyway.
    local function half(rest) return rest == 0 or (padding and thin(rest)) end

    -- Lines along X come first: the first part must be unrotated.
    for k = 0, Y.n do
        if k == 0 and half(Y.lo) then edge(SW, SE, W, Y.lo)
        elseif k == Y.n and half(Y.hi) then edge(NE, NW, W, Y.hi)
        else line(RIDGE_RUN, W, 0, function(s) return s, Y.lo + k * G end) end
    end
    for k = 0, X.n do
        if k == 0 and half(X.lo) then edge(NW, SW, D, X.lo)
        elseif k == X.n and half(X.hi) then edge(SE, NE, D, X.hi)
        else line(RIDGE_RUN, D, 90, function(s) return X.lo + k * G, s end) end
    end

    for _, c in ipairs({SW, SE, NE, NW}) do
        local at = {c.x + c.ix * R, c.y + c.iy * R, 0}
        if plain(c) then
            add{shape = "stl", file = "assets/plate_corner.stl", at = at, rot = c.rot}
        elseif padding then
            add{shape = "stl", file = "assets/plate_inner_corner.stl", rot = c.rot,
                at = {at[1] + c.ix * c.rx, at[2] + c.iy * c.ry, 0}}
            add{shape = "stl", file = "assets/plate_trim_corner.stl", at = at, rot = c.rot, role = "negative"}
        end
    end

    -- Padding: a solid strip per side. Next to a half ridge it would only touch, which can leave pinholes
    -- in the slices, so a slightly lower strip reaches into the ridge.
    local function pad(rest, place)
        if rest == 0 then return end
        place(rest, S.PLATE_H)
        if thin(rest) then place(rest + S.PLATE_SEAM, S.PLATE_H - S.PLATE_SEAM) end
    end
    if padding then
        pad(X.lo, function(w, h) cube(0, 0, w, D, h) end)
        pad(X.hi, function(w, h) cube(W - w, 0, w, D, h) end)
        pad(Y.lo, function(w, h) cube(0, 0, W, w, h) end)
        pad(Y.hi, function(w, h) cube(0, D - w, W, w, h) end)
    else
        -- Cut: trim the part of a ridge that sticks out. PrusaSlicer counts this in the size it shows.
        if thin(X.lo) then cube(-3, -1, 3, D + 2, S.PLATE_H, "negative") end
        if thin(X.hi) then cube(W, -1, 3, D + 2, S.PLATE_H, "negative") end
        if thin(Y.lo) then cube(-1, -3, W + 2, 3, S.PLATE_H, "negative") end
        if thin(Y.hi) then cube(-1, D, W + 2, 3, S.PLATE_H, "negative") end
    end
    -- Negatives go last: PrusaSlicer 2 lets them cut only the solids listed before them.
    for _, p in ipairs(negatives) do parts[#parts + 1] = p end
    return parts
end

return M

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
    local parts = {}
    local function add(p)
        p.rot, p.role = p.rot or 0, p.role or "solid"
        parts[#parts + 1] = p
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
    -- Half ridge along the side from corner a to corner b, making room for rounded corners.
    local function edge(a, b, length)
        local from, to = plain(a) and R or 0, plain(b) and R or 0
        local dx, dy = (b.x - a.x) / length, (b.y - a.y) / length
        line(EDGE_RUN, length - from - to, a.rot, function(s) return a.x + dx * (from + s), a.y + dy * (from + s) end)
    end

    -- Lines along X come first: the first part must be unrotated.
    for k = 0, Y.n do
        if k == 0 and Y.lo == 0 then edge(SW, SE, W)
        elseif k == Y.n and Y.hi == 0 then edge(NE, NW, W)
        else line(RIDGE_RUN, W, 0, function(s) return s, Y.lo + k * G end) end
    end
    for k = 0, X.n do
        if k == 0 and X.lo == 0 then edge(NW, SW, D)
        elseif k == X.n and X.hi == 0 then edge(SE, NE, D)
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

    if padding then
        if X.lo > 0 then cube(0, 0, X.lo, D, S.PLATE_H) end
        if X.hi > 0 then cube(W - X.hi, 0, X.hi, D, S.PLATE_H) end
        if Y.lo > 0 then cube(0, 0, W, Y.lo, S.PLATE_H) end
        if Y.hi > 0 then cube(0, D - Y.hi, W, Y.hi, S.PLATE_H) end
    end

    -- A grid line closer to the side than half a ridge would stick out: cut that off.
    local function sticks_out(rest) return rest > 0 and rest < S.PLATE_RIDGE_HALF end
    local h = S.PLATE_TRIM_H
    if sticks_out(X.lo) then cube(-3, -1, 3, D + 2, h, "negative") end
    if sticks_out(X.hi) then cube(W, -1, 3, D + 2, h, "negative") end
    if sticks_out(Y.lo) then cube(-1, -3, W + 2, 3, h, "negative") end
    if sticks_out(Y.hi) then cube(-1, D, W + 2, 3, h, "negative") end
    return parts
end

return M

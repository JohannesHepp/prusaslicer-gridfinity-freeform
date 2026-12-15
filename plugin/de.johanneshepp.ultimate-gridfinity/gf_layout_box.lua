-- Box layout: validated settings -> list of part descriptors. Pure data: no api, no PrusaSlicer.
-- Bin outline spans x in [0, W], y in [0, D]; z = 0 is the bottom of the feet.
--   {shape="stl", file=, at={x,y,z}, rot=deg_about_z, role="solid"|"negative"}
--   {shape="cube", size={sx,sy,sz}, at={min_x,min_y,min_z}, role=}
--   {shape="cylinder", r=, h=, at={centre_x,centre_y,base_z}, role=}
-- parts[1] is always an unrotated solid (the emitter uses it as the main volume).
local M = {}

-- Arc centres of a rounded rectangle in BL, BR, TR, TL order, with the rotation that turns a corner
-- piece modelled in the x<=0, y<=0 quadrant into that corner.
local function corners(S, x0, y0, x1, y1)
    local R = S.R
    return {
        {x = x0 + R, y = y0 + R, rot = 0},
        {x = x1 - R, y = y0 + R, rot = 90},
        {x = x1 - R, y = y1 - R, rot = 180},
        {x = x0 + R, y = y1 - R, rot = 270},
    }
end

-- A profile swept around the rounded rectangle box = {x0, y0, x1, y1}: straight runs (modelled along +x,
-- inset along +y; rot 0 south, 90 east, 180 north, 270 west) plus four corner pieces.
local function add_profile_ring(add, S, tile, box, z, corner_file, run_file)
    local x0, y0, x1, y1 = box[1], box[2], box[3], box[4]
    local R = S.R
    for _, s in ipairs(assert(tile.cover(x1 - x0 - 2 * R, S.RUNS))) do
        add{shape = "stl", file = run_file(s.len), at = {x0 + R + s.start, y0, z}, rot = 0, role = "solid"}
        add{shape = "stl", file = run_file(s.len), at = {x1 - R - s.start, y1, z}, rot = 180, role = "solid"}
    end
    for _, s in ipairs(assert(tile.cover(y1 - y0 - 2 * R, S.RUNS))) do
        add{shape = "stl", file = run_file(s.len), at = {x1, y0 + R + s.start, z}, rot = 90, role = "solid"}
        add{shape = "stl", file = run_file(s.len), at = {x0, y1 - R - s.start, z}, rot = 270, role = "solid"}
    end
    for _, c in ipairs(corners(S, x0, y0, x1, y1)) do
        add{shape = "stl", file = corner_file, at = {c.x, c.y, z}, rot = c.rot, role = "solid"}
    end
end

local function cell_box(S, G, i, j)
    local x0, y0 = G * i, G * j
    return {x0, y0, x0 + G - 2 * S.CLEAR, y0 + G - 2 * S.CLEAR}
end

local function add_cells(add, S, tile, cfg)
    local G, ts = cfg.G, S.tstr(cfg.t)
    for j = 0, cfg.y - 1 do
        for i = 0, cfg.x - 1 do
            local cx, cy = S.cell_center(G, i), S.cell_center(G, j)
            if S.is_standard(G) then
                local file = cfg.hollow and ("assets/cell_hollow_t" .. ts .. ".stl") or "assets/foot_solid.stl"
                add{shape = "stl", file = file, at = {cx, cy, 0}, rot = 0, role = "solid"}
            else
                -- Centre cube first (it is the unrotated main volume for cell 0,0), then the profile ring.
                local core = S.cell_half(G) - S.CORNER_MAX_INSET
                local h = cfg.hollow and cfg.t or S.FOOT_H
                add{shape = "cube", size = {2 * core, 2 * core, h}, at = {cx - core, cy - core, 0}, role = "solid"}
                if cfg.hollow then
                    add_profile_ring(add, S, tile, cell_box(S, G, i, j), 0, "assets/shell_t" .. ts .. "_corner.stl",
                        function(len) return string.format("assets/shell_t%s_run%g.stl", ts, len) end)
                else
                    add_profile_ring(add, S, tile, cell_box(S, G, i, j), 0, "assets/foot_corner.stl",
                        function(len) return string.format("assets/foot_run%g.stl", len) end)
                end
            end
        end
    end
end

-- Returns the z where the outer walls start.
local function add_floor(add, S, cfg, W, D)
    local G, t = cfg.G, cfg.t
    if cfg.hollow then
        if not S.is_standard(G) then
            -- Close the frame between cells: ridge strips on inner grid lines, fillers at cell corners.
            local z, ts = S.FOOT_H, S.tstr(t)
            for k = 1, cfg.x - 1 do
                add{shape = "cube", size = {2 * S.STRIP_HALF, D, t}, at = {S.grid_line(G, k) - S.STRIP_HALF, 0, z},
                    role = "solid"}
            end
            for k = 1, cfg.y - 1 do
                add{shape = "cube", size = {W, 2 * S.STRIP_HALF, t}, at = {0, S.grid_line(G, k) - S.STRIP_HALF, z},
                    role = "solid"}
            end
            for j = 0, cfg.y - 1 do
                for i = 0, cfg.x - 1 do
                    local b = cell_box(S, G, i, j)
                    for _, c in ipairs(corners(S, b[1], b[2], b[3], b[4])) do
                        local edge_x = math.abs(c.x - S.R) < 1e-6 or math.abs(c.x - (W - S.R)) < 1e-6
                        local edge_y = math.abs(c.y - S.R) < 1e-6 or math.abs(c.y - (D - S.R)) < 1e-6
                        if not (edge_x and edge_y) then
                            add{shape = "stl", file = "assets/frame_corner_t" .. ts .. ".stl", at = {c.x, c.y, z},
                                rot = c.rot, role = "solid"}
                        end
                    end
                end
            end
        end
        -- Trim anything that reaches past the rounded bin outline at frame height.
        local h = S.FOOT_H + t + 0.1 - S.TRIM_Z
        add{shape = "cube", size = {W + 2, 1, h}, at = {-1, -1, S.TRIM_Z}, role = "negative"}
        add{shape = "cube", size = {W + 2, 1, h}, at = {-1, D, S.TRIM_Z}, role = "negative"}
        add{shape = "cube", size = {1, D + 2, h}, at = {-1, -1, S.TRIM_Z}, role = "negative"}
        add{shape = "cube", size = {1, D + 2, h}, at = {W, -1, S.TRIM_Z}, role = "negative"}
        for _, c in ipairs(corners(S, 0, 0, W, D)) do
            add{shape = "stl", file = "assets/trim_corner.stl", at = {c.x, c.y, S.TRIM_Z}, rot = c.rot,
                role = "negative"}
        end
        return S.FOOT_H
    end
    local R, h = S.R, S.SOLID_FLOOR_TOP - S.FOOT_H
    add{shape = "cube", size = {W, D - 2 * R, h}, at = {0, R, S.FOOT_H}, role = "solid"}
    add{shape = "cube", size = {W - 2 * R, D, h}, at = {R, 0, S.FOOT_H}, role = "solid"}
    for _, c in ipairs(corners(S, 0, 0, W, D)) do
        add{shape = "cylinder", r = R, h = h, at = {c.x, c.y, S.FOOT_H}, role = "solid"}
    end
    return S.SOLID_FLOOR_TOP
end

local function add_walls(add, S, tile, cfg, W, D, base, top)
    local H = top - base
    if H <= 1e-9 then return end
    local R, t = S.R, cfg.t
    add{shape = "cube", size = {W - 2 * R, t, H}, at = {R, 0, base}, role = "solid"}
    add{shape = "cube", size = {W - 2 * R, t, H}, at = {R, D - t, base}, role = "solid"}
    add{shape = "cube", size = {t, D - 2 * R, H}, at = {0, R, base}, role = "solid"}
    add{shape = "cube", size = {t, D - 2 * R, H}, at = {W - t, R, base}, role = "solid"}
    local segs = assert(tile.cover(H, S.TUBE_HEIGHTS))
    for _, c in ipairs(corners(S, 0, 0, W, D)) do
        for _, s in ipairs(segs) do
            add{shape = "stl", file = string.format("assets/tube_t%s_h%g.stl", S.tstr(t), s.len),
                at = {c.x, c.y, base + s.start}, rot = c.rot, role = "solid"}
        end
    end
end

local function add_lip(add, S, tile, cfg, W, D, top)
    if cfg.lip ~= "Standard" then return end
    add_profile_ring(add, S, tile, {0, 0, W, D}, top, "assets/lip_std_corner.stl",
        function(len) return string.format("assets/lip_std_run%g.stl", len) end)
end

local function hole_positions(S, cfg, style)
    local G, off = cfg.G, S.magnet_offset(cfg.G)
    if style == "Standard" then
        local pts = {}
        for j = 0, cfg.y - 1 do
            for i = 0, cfg.x - 1 do
                for _, o in ipairs({{-1, -1}, {1, -1}, {1, 1}, {-1, 1}}) do
                    pts[#pts + 1] = {S.cell_center(G, i) + o[1] * off, S.cell_center(G, j) + o[2] * off}
                end
            end
        end
        return pts
    elseif style == "Corner" then
        local x0, x1 = S.cell_center(G, 0) - off, S.cell_center(G, cfg.x - 1) + off
        local y0, y1 = S.cell_center(G, 0) - off, S.cell_center(G, cfg.y - 1) + off
        return {{x0, y0}, {x1, y0}, {x1, y1}, {x0, y1}}
    end
    return {}
end

local function add_holes(add, S, cfg)
    local by_key, order = {}, {}
    local function hole(p, r, depth)
        local key = string.format("%.3f,%.3f", p[1], p[2])
        if not by_key[key] then
            by_key[key] = {x = p[1], y = p[2], holes = {}}
            order[#order + 1] = key
        end
        local list = by_key[key].holes
        list[#list + 1] = {r = r, depth = depth}
    end
    for _, p in ipairs(hole_positions(S, cfg, cfg.magnets)) do hole(p, cfg.magnet_r, cfg.magnet_h) end
    for _, p in ipairs(hole_positions(S, cfg, cfg.screws)) do hole(p, S.SCREW_R, cfg.screw_depth) end
    for _, key in ipairs(order) do
        local pos = by_key[key]
        if cfg.hollow then
            local br, bh = 0, 0
            for _, h in ipairs(pos.holes) do
                br = math.max(br, h.r)
                bh = math.max(bh, h.depth)
            end
            add{shape = "cylinder", r = br + cfg.t, h = bh + cfg.t, at = {pos.x, pos.y, 0}, role = "solid"}
        end
        for _, h in ipairs(pos.holes) do
            add{shape = "cylinder", r = h.r, h = h.depth + 0.01, at = {pos.x, pos.y, -0.01}, role = "negative"}
        end
    end
end

-- Offsets (relative to the divider centre) of 0.4 mm fill-side slices covering a divider of width w.
local function slice_offsets(S, w)
    local n = math.max(1, math.ceil(w / (2 * S.FILL_HALF) - 1e-9))
    if n == 1 then return {0} end
    local first = -w / 2 + S.FILL_HALF
    local step = (w - 2 * S.FILL_HALF) / (n - 1)
    local out = {}
    for k = 0, n - 1 do out[#out + 1] = first + k * step end
    return out
end

local function on_grid_line(S, G, c)
    local g = math.floor((c + S.CLEAR) / G + 0.5)
    return math.abs(c - S.grid_line(G, g)) < 1e-6
end

-- Fill every pocket crossed by a divider at coordinate c (axis "x": divider runs along Y).
local function add_pocket_fills(add, S, cfg, axis, c, w)
    local G, t = cfg.G, cfg.t
    local file = "assets/fill_side_t" .. S.tstr(t) .. ".stl"
    local reach = S.pocket_bottom_inset(t) + S.FILL_REACH - 0.1
    local z0 = t - S.FILL_GROW
    local h = S.FOOT_H + t - z0
    local cells = axis == "x" and cfg.y or cfg.x
    for k = 0, cells - 1 do
        local lo = G * k
        local hi = lo + G - 2 * S.CLEAR
        if axis == "x" then
            add{shape = "cube", size = {w, hi - lo - 2 * reach, h}, at = {c - w / 2, lo + reach, z0}, role = "solid"}
            for _, o in ipairs(slice_offsets(S, w)) do
                add{shape = "stl", file = file, at = {c + o, lo, 0}, rot = 0, role = "solid"}
                add{shape = "stl", file = file, at = {c + o, hi, 0}, rot = 180, role = "solid"}
            end
        else
            add{shape = "cube", size = {hi - lo - 2 * reach, w, h}, at = {lo + reach, c - w / 2, z0}, role = "solid"}
            for _, o in ipairs(slice_offsets(S, w)) do
                add{shape = "stl", file = file, at = {lo, c + o, 0}, rot = 270, role = "solid"}
                add{shape = "stl", file = file, at = {hi, c + o, 0}, rot = 90, role = "solid"}
            end
        end
    end
end

local function add_dividers(add, S, cfg, W, D, top)
    local floor_z = cfg.hollow and (S.FOOT_H + cfg.t) or S.SOLID_FLOOR_TOP
    local H = top - floor_z
    if H <= 1e-9 then return end
    local w, t = cfg.inner, cfg.t
    for _, x in ipairs(cfg.div_x or {}) do
        add{shape = "cube", size = {w, D - 2 * t, H}, at = {x - w / 2, t, floor_z}, role = "solid"}
        if cfg.hollow and not on_grid_line(S, cfg.G, x) then add_pocket_fills(add, S, cfg, "x", x, w) end
    end
    for _, y in ipairs(cfg.div_y or {}) do
        add{shape = "cube", size = {W - 2 * t, w, H}, at = {t, y - w / 2, floor_z}, role = "solid"}
        if cfg.hollow and not on_grid_line(S, cfg.G, y) then add_pocket_fills(add, S, cfg, "y", y, w) end
    end
end

function M.build(cfg)
    local S = require("gf_spec")
    local tile = require("gf_tile")
    local parts = {}
    local function add(p) parts[#parts + 1] = p end
    local W, D = S.outline(cfg.G, cfg.x), S.outline(cfg.G, cfg.y)
    local top = S.UNIT_Z * cfg.z
    add_cells(add, S, tile, cfg)
    local base = add_floor(add, S, cfg, W, D)
    add_walls(add, S, tile, cfg, W, D, base, top)
    add_lip(add, S, tile, cfg, W, D, top)
    add_holes(add, S, cfg)
    add_dividers(add, S, cfg, W, D, top)
    return parts
end

return M

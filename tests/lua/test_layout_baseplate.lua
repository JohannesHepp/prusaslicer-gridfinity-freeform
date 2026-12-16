local T = require("t")
local S = require("gf_spec")
local V = require("gf_validate")
local footprint = require("footprint")
local PAD, CUT = S.SIZE_MODES[2].label, S.SIZE_MODES[3].label

local function plate(over)
    local o = {name = "", grid_size = 42.0, x_units = 2, y_units = 2, total_x = 0, total_y = 0, align_x = 0, align_y = 0}
    for k, v in pairs(over) do o[k] = v end
    local cfg, e = V.baseplate(o)
    T.eq(#e, 0, table.concat(e, "; "))
    return cfg, require("gf_layout_baseplate").build(cfg)
end

local function custom(mode, x, y, ax, ay)
    return {size_mode = mode, total_x = x, total_y = y, align_x = ax or 0, align_y = ay or 0}
end

local function kind(p)
    if p.shape == "cube" then
        if p.role == "negative" then return "strip" end
        return p.size[3] < 4.6 and "seam" or "pad"
    end
    return (p.file:gsub("^assets/plate_", ""):gsub("[%d.]*%.?stl$", ""))
end

local function counts(parts)
    local n, out = {}, {}
    for _, p in ipairs(parts) do n[kind(p)] = (n[kind(p)] or 0) + 1 end
    for k, v in pairs(n) do out[#out + 1] = k .. "=" .. v end
    table.sort(out)
    return table.concat(out, " ")
end

-- The plate's shape at z = 0 from the spec, independent of how the layout builds it.
local function expected(cfg, x, y)
    local X, Y, G = cfg.x, cfg.y, cfg.G
    if x < 0 or y < 0 or x > X.size or y > Y.size then return false end
    local in_pad = x < X.lo or x > X.size - X.hi or y < Y.lo or y > Y.size - Y.hi
    local near_line = false
    for k = 0, X.n do near_line = near_line or math.abs(x - X.lo - k * G) <= 2.85 end
    for k = 0, Y.n do near_line = near_line or math.abs(y - Y.lo - k * G) <= 2.85 end
    for _, c in ipairs({{0, 0}, {1, 0}, {1, 1}, {0, 1}}) do
        local rx, ry = c[1] == 0 and X.lo or X.hi, c[2] == 0 and Y.lo or Y.hi
        -- Distances from the plate's two outer sides at this corner.
        local dx = c[1] == 0 and x or X.size - x
        local dy = c[2] == 0 and y or Y.size - y
        if cfg.mode == "padding" or (rx == 0 and ry == 0) then
            if dx < 4 and dy < 4 and (dx - 4) ^ 2 + (dy - 4) ^ 2 > 16 then return false end
            local gx, gy = dx - rx - 4, dy - ry - 4
            if gx < 0 and gy < 0 and gx >= -4 and gy >= -4 and gx ^ 2 + gy ^ 2 > 1.15 ^ 2 then near_line = true end
        end
    end
    return near_line or (cfg.mode == "padding" and in_pad)
end

local function check(label, over, want)
    T.test("baseplate layout: " .. label, function()
        local cfg, parts = plate(over)
        if want then T.eq(counts(parts), want) end
        T.eq(parts[1].role, "solid"); T.eq(parts[1].rot or 0, 0)
        local tested = 0
        for x = -4 + 0.37, cfg.x.size + 4, 0.71 do
            for y = -4 + 0.37, cfg.y.size + 4, 0.71 do
                local e = expected(cfg, x, y)
                local edge = false
                for _, d in ipairs({{0.05, 0}, {-0.05, 0}, {0, 0.05}, {0, -0.05}}) do
                    edge = edge or expected(cfg, x + d[1], y + d[2]) ~= e
                end
                if not edge then
                    tested = tested + 1
                    T.eq(footprint.solid_at(parts, x, y), e, string.format("solid at (%.2f, %.2f)", x, y))
                end
            end
        end
        T.truthy(tested > 1000, "too few points tested")
        -- Only Cut with a very thin rest needs a trim outside the plate.
        if not (want or ""):find("strip", 1, true) then
            local lo, hi = footprint.bounds(parts)
            T.near(lo[1], 0); T.near(lo[2], 0); T.near(hi[1], cfg.x.size); T.near(hi[2], cfg.y.size)
        end
    end)
end

check("2x2 on the standard grid", {}, "corner=4 ridge_run=4 run=12")
check("1x1 on the standard grid", {x_units = 1, y_units = 1}, "corner=4 run=8")
check("2x2 on a 36 mm grid", {grid_size = 36.0}, "corner=4 ridge_run=10 run=16")
check("3x1 on a 41.5 mm grid", {grid_size = 41.5, x_units = 3, y_units = 1})
check("94x94 padding", custom(PAD, 94, 94), "inner_corner=4 pad=4 ridge_run=24 trim_corner=4")
check("94x94 padding, grid front left", custom(PAD, 94, 94, -1, -1),
    "corner=1 inner_corner=3 pad=2 ridge_run=16 run=8 trim_corner=3")
check("94x94 cut", custom(CUT, 94, 94), "ridge_run=24")
check("94x94 cut, grid front left", custom(CUT, 94, 94, -1, -1), "corner=1 ridge_run=16 run=8")
check("94x84 cut", custom(CUT, 94, 84), "ridge_run=10 run=8")
check("86x86 cut, rest thinner than a ridge", custom(CUT, 86, 86), "ridge_run=18 strip=4")
check("86x86 padding, rest thinner than a ridge", custom(PAD, 86, 86),
    "inner_corner=4 pad=4 ridge_run=6 run=12 seam=4 trim_corner=4")
check("84.1x84 padding, thinnest rest", custom(PAD, 84.1, 84))
for ax = -1, 1 do
    for ay = -1, 1 do
        check(string.format("94x100 padding, align %d/%d", ax, ay), custom(PAD, 94, 100, ax, ay))
        check(string.format("94x100 cut, align %d/%d", ax, ay), custom(CUT, 94, 100, ax, ay))
    end
end

T.test("baseplate layout: cut leaves the partial cells open, padding fills them", function()
    local _, cut = plate(custom(CUT, 94, 94))
    local _, pad = plate(custom(PAD, 94, 94))
    T.eq(footprint.solid_at(cut, 2, 5), true); T.eq(footprint.solid_at(cut, 2, 26), false)
    T.eq(footprint.solid_at(pad, 2, 26), true)
end)

T.test("baseplate layout: no cube is higher than the plate, so its shown height is right", function()
    for _, o in ipairs({custom(PAD, 86, 86), custom(CUT, 86, 86)}) do
        local _, parts = plate(o)
        for _, p in ipairs(parts) do
            T.near(p.at[3], 0)
            if p.shape == "cube" then T.near(p.size[3], kind(p) == "seam" and 4.55 or 4.65) end
        end
    end
end)

-- PrusaSlicer 2 lets a negative volume cut only the solids listed before it; alpha15 cuts them all.
T.test("baseplate layout: negative parts come after every solid", function()
    for _, o in ipairs({custom(PAD, 94, 94), custom(PAD, 86, 86, -1, 1), custom(CUT, 86, 86)}) do
        local _, parts = plate(o)
        local seen = false
        for _, p in ipairs(parts) do
            if p.role == "negative" then seen = true
            else T.truthy(not seen, "a solid follows a negative part") end
        end
        T.truthy(seen, "expected negative parts")
    end
end)

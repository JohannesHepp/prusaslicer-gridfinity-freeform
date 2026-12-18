local T = require("t")
local Box = require("gf_layout_box")

local function cfg(over)
    local c = {G = 42.0, x = 2, y = 1, hollow = false, t = 1.5, grid = true}
    for k, v in pairs(over or {}) do c[k] = v end
    return c
end

local function build(over) return require("gf_layout_lid").build(cfg(over)) end

local function count(parts, pred)
    local n = 0
    for _, p in ipairs(parts) do if pred(p) then n = n + 1 end end
    return n
end

local function with_file(name) return function(p) return p.file == "assets/" .. name end end
local function file_has(s) return function(p) return p.file ~= nil and p.file:find(s, 1, true) ~= nil end end

local function same(a, b, where)
    if type(a) == "table" and type(b) == "table" then
        for k, v in pairs(a) do same(v, b[k], where .. "." .. tostring(k)) end
        for k, v in pairs(b) do same(a[k], v, where .. "." .. tostring(k)) end
    elseif type(a) == "number" and type(b) == "number" then
        T.near(a, b, 1e-9, where)
    else
        T.eq(a, b, where)
    end
end

local combos = {}
for _, G in ipairs({42.0, 36.0}) do
    for _, n in ipairs({1, 2}) do
        for _, hollow in ipairs({false, true}) do
            combos[#combos + 1] = {G = G, x = n, y = n, hollow = hollow}
        end
    end
end

-- Covered interval of the runs with rotation `rot`, measured along their direction from `origin`.
local function run_span(parts, rot, along)
    local lo, hi = math.huge, -math.huge
    for _, p in ipairs(parts) do
        local len = p.file and p.file:match("^assets/foot_run([%d.]+)%.stl$")
        if len and p.rot == rot then
            local s = p.at[along]
            lo, hi = math.min(lo, s), math.max(hi, s + tonumber(len))
        end
    end
    return lo, hi
end

local function max_solid_cube_top(parts)
    local top = 0
    for _, p in ipairs(parts) do
        if p.shape == "cube" and p.role == "solid" then top = math.max(top, p.at[3] + p.size[3]) end
    end
    return top
end

T.test("lid layout: with grid equals the Box's bottom", function()
    for _, c in ipairs(combos) do
        local lid = build(c)
        local box_cfg = cfg(c)
        box_cfg.lip, box_cfg.height = "None", c.hollow and 4.75 or 7.0
        local where = string.format("G%g %dx%d hollow=%s", c.G, c.x, c.y, tostring(c.hollow))
        same(lid, Box.build(box_cfg), where)
    end
end)

T.test("lid layout: no walls or lip", function()
    for _, c in ipairs(combos) do
        for _, grid in ipairs({true, false}) do
            c.grid = grid
            local parts = build(c)
            T.eq(count(parts, file_has("tube_")), 0)
            T.eq(count(parts, file_has("lip_")), 0)
        end
    end
end)

T.test("lid layout: filled whole foot at 42", function()
    local parts = build({grid = false})
    T.eq(parts[1].shape, "cube"); T.eq(parts[1].rot or 0, 0); T.eq(parts[1].role, "solid")
    T.near(parts[1].at[1], 3.7); T.near(parts[1].at[2], 3.7); T.near(parts[1].at[3], 0)
    T.near(parts[1].size[1], 83.5 - 7.4); T.near(parts[1].size[2], 41.5 - 7.4); T.near(parts[1].size[3], 4.75)
    T.eq(count(parts, with_file("foot_corner.stl")), 4)
    T.eq(count(parts, with_file("foot_solid.stl")), 0)
    local lo, hi = run_span(parts, 0, 1)
    T.near(lo, 3.75); T.near(hi, 79.75)
    lo, hi = run_span(parts, 90, 2)
    T.near(lo, 3.75); T.near(hi, 37.75)
    T.near(max_solid_cube_top(parts), 7.0)
end)

T.test("lid layout: hollow whole foot at 42 uses the shell ring", function()
    local parts = build({grid = false, hollow = true})
    T.eq(count(parts, file_has("cell_hollow_")), 0)
    T.eq(count(parts, with_file("shell_t1.5_corner.stl")), 4)
    T.eq(count(parts, file_has("frame_corner_")), 0)
    T.eq(count(parts, function(p) return p.role == "negative" end), 8)
    T.eq(parts[1].shape, "cube"); T.near(parts[1].size[3], 1.5)
    T.truthy(max_solid_cube_top(parts) <= 4.75 + 1.5 + 1e-9, "no solid above the lid")
end)

T.test("lid layout: hollow whole foot at 36 has no strips or fillers", function()
    local parts = build({G = 36.0, x = 2, y = 2, grid = false, hollow = true})
    T.eq(count(parts, file_has("frame_corner_")), 0)
    T.eq(count(parts, function(p)
        return p.shape == "cube" and p.role == "solid" and math.abs(p.at[3] - 4.75) < 1e-9
    end), 0)
end)

T.test("lid layout: smallest whole foot builds", function()
    local parts = build({G = 20.0, x = 1, y = 1, hollow = true, grid = false})
    T.eq(count(parts, with_file("shell_t1.5_corner.stl")), 4)
end)

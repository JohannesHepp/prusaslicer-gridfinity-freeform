local T = require("t")
local L = require("gf_layout_box")

local function cfg(over)
    local c = {G = 42.0, x = 1, y = 1, z = 3, bottom = "Solid", hollow = false, t = 1.5, inner = 0.8,
               lip = "Standard", magnets = "None", screws = "None", magnet_r = 3.1, magnet_h = 2.1,
               screw_depth = 6.0, div_x = {}, div_y = {}}
    for k, v in pairs(over or {}) do c[k] = v end
    return c
end

local function count(parts, pred)
    local n = 0
    for _, p in ipairs(parts) do if pred(p) then n = n + 1 end end
    return n
end

local function with_file(name) return function(p) return p.file == "assets/" .. name end end

T.test("layout: solid 1x1x3 on the standard grid", function()
    local parts = L.build(cfg())
    T.eq(#parts, 31)
    T.eq(parts[1].file, "assets/foot_solid.stl"); T.eq(parts[1].rot, 0)
    T.near(parts[1].at[1], 20.75); T.near(parts[1].at[2], 20.75)
    T.eq(count(parts, with_file("tube_t1.5_h7.stl")), 8)
    T.eq(count(parts, with_file("lip_std_run32.stl")), 4)
    T.eq(count(parts, with_file("lip_std_run2.stl")), 4)
    T.eq(count(parts, with_file("lip_std_corner.stl")), 4)
    T.eq(count(parts, function(p) return p.role == "negative" end), 0)
end)

T.test("layout: solid walls start on the floor and reach 7*Z", function()
    for _, p in ipairs(L.build(cfg())) do
        if p.shape == "cube" and p.size[3] > 3 then
            T.near(p.at[3], 7.0); T.near(p.at[3] + p.size[3], 21.0)
        end
    end
end)

T.test("layout: lip pieces sit on the wall top with correct rotations", function()
    local rots = {}
    for _, p in ipairs(L.build(cfg())) do
        if p.file == "assets/lip_std_run32.stl" then
            T.near(p.at[3], 21.0)
            rots[p.rot] = p.at
        end
    end
    T.near(rots[0][1], 3.75); T.near(rots[0][2], 0)
    T.near(rots[90][1], 41.5); T.near(rots[90][2], 3.75)
    T.near(rots[180][1], 37.75); T.near(rots[180][2], 41.5)
    T.near(rots[270][1], 0); T.near(rots[270][2], 37.75)
end)

T.test("layout: no lip when lip is None", function()
    local parts = L.build(cfg({lip = "None"}))
    T.eq(count(parts, function(p) return p.file and p.file:find("lip_", 1, true) end), 0)
end)

T.test("layout: hollow 2x1x3 on the standard grid uses whole shell cells", function()
    local parts = L.build(cfg({x = 2, bottom = "Hollow", hollow = true}))
    T.eq(#parts, 40)
    T.eq(count(parts, with_file("cell_hollow_t1.5.stl")), 2)
    T.eq(count(parts, function(p) return p.role == "negative" end), 8)
    T.eq(count(parts, with_file("tube_t1.5_h2.25.stl")), 4)
    T.eq(count(parts, with_file("lip_std_run42.stl")), 2)
    T.eq(count(parts, function(p) return p.file and p.file:find("frame_corner", 1, true) end), 0)
end)

T.test("layout: Z=1 solid bin has no wall parts", function()
    local parts = L.build(cfg({z = 1}))
    T.eq(count(parts, function(p) return p.file and p.file:find("tube_", 1, true) end), 0)
end)

T.test("layout: solid 1x1x3 on a 36 mm grid is assembled from pieces", function()
    local parts = L.build(cfg({G = 36.0}))
    T.eq(#parts, 51)
    T.eq(parts[1].shape, "cube"); T.eq(parts[1].role, "solid")
    T.near(parts[1].at[1], 3.7); T.near(parts[1].size[1], 28.1); T.near(parts[1].size[3], 4.75)
    T.eq(count(parts, with_file("foot_corner.stl")), 4)
    T.eq(count(parts, with_file("foot_run16.stl")), 4)
    T.eq(count(parts, function(p) return p.file and p.file:find("foot_solid", 1, true) end), 0)
end)

T.test("layout: hollow 2x2x3 on a 36 mm grid has strips, fillers and shells", function()
    local parts = L.build(cfg({G = 36.0, x = 2, y = 2, bottom = "Hollow", hollow = true}))
    T.eq(#parts, 126)
    T.eq(count(parts, with_file("shell_t1.5_corner.stl")), 16)
    T.eq(count(parts, with_file("frame_corner_t1.5.stl")), 12)
    T.eq(count(parts, function(p)
        return p.shape == "cube" and math.abs(p.at[3] - 4.75) < 1e-9 and math.abs(p.size[3] - 1.5) < 1e-9
    end), 2)
    T.eq(count(parts, function(p) return p.role == "negative" end), 8)
    for _, p in ipairs(parts) do
        if p.file == "assets/frame_corner_t1.5.stl" then
            T.truthy(not (math.abs(p.at[1] - 3.75) < 1e-9 and math.abs(p.at[2] - 3.75) < 1e-9),
                "no filler at a bin corner")
        end
    end
end)

local function cylinders(parts, role)
    local out = {}
    for _, p in ipairs(parts) do
        if p.shape == "cylinder" and p.role == role then out[#out + 1] = p end
    end
    return out
end

T.test("holes: solid 2x1 standard magnets", function()
    local holes = cylinders(L.build(cfg({x = 2, magnets = "Standard"})), "negative")
    T.eq(#holes, 8)
    T.near(holes[1].r, 3.1); T.near(holes[1].h, 2.11); T.near(holes[1].at[3], -0.01)
    T.near(holes[1].at[1], 7.75); T.near(holes[1].at[2], 7.75)
end)

T.test("holes: magnet offset follows the grid size", function()
    local holes = cylinders(L.build(cfg({G = 36.0, x = 2, magnets = "Standard"})), "negative")
    T.eq(#holes, 8)
    T.near(holes[5].at[1], 43.75); T.near(holes[5].at[2], 7.75)
end)

T.test("holes: corner style uses only the bin's outer corners", function()
    local holes = cylinders(L.build(cfg({x = 3, y = 3, magnets = "Corner"})), "negative")
    T.eq(#holes, 4)
    T.near(holes[3].at[1], 117.75); T.near(holes[3].at[2], 117.75)
end)

T.test("holes: hollow adds one boss per position sized to the deepest hole", function()
    local parts = L.build(cfg({x = 2, bottom = "Hollow", hollow = true, magnets = "Standard", screws = "Standard",
                               screw_depth = 3.25}))
    local bosses = cylinders(parts, "solid")
    T.eq(#bosses, 8)
    T.near(bosses[1].r, 4.6); T.near(bosses[1].h, 4.75); T.near(bosses[1].at[3], 0)
    T.eq(#cylinders(parts, "negative"), 16)
end)

local function fill_sides(parts)
    local out = {}
    for _, p in ipairs(parts) do
        if p.file and p.file:find("assets/fill_side_t", 1, true) then out[#out + 1] = p end
    end
    return out
end

local function cube_at_z(parts, z)
    local out = {}
    for _, p in ipairs(parts) do
        if p.shape == "cube" and math.abs(p.at[3] - z) < 1e-9 then out[#out + 1] = p end
    end
    return out
end

T.test("dividers: hollow divider through a pocket gets a fill", function()
    local parts = L.build(cfg({bottom = "Hollow", hollow = true, div_x = {20.75}}))
    local f = fill_sides(parts)
    T.eq(#f, 4)
    T.near(f[1].at[1], 20.55); T.near(f[1].at[2], 0); T.eq(f[1].rot, 0)
    T.near(f[2].at[2], 41.5); T.eq(f[2].rot, 180)
    T.near(f[3].at[1], 20.95)
    local centre = cube_at_z(parts, 1.45)
    T.eq(#centre, 1)
    T.near(centre[1].at[1], 20.35); T.near(centre[1].at[2], 3.85)
    T.near(centre[1].size[2], 33.8); T.near(centre[1].size[3], 4.8)
    local divider = cube_at_z(parts, 6.25)
    T.eq(#divider, 1)
    T.near(divider[1].at[1], 20.35); T.near(divider[1].at[2], 1.5)
    T.near(divider[1].size[2], 38.5); T.near(divider[1].size[3], 14.75)
end)

T.test("dividers: divider on a ridge needs no fill", function()
    local parts = L.build(cfg({x = 2, bottom = "Hollow", hollow = true, div_x = {41.75}}))
    T.eq(#fill_sides(parts), 0)
    T.eq(#cube_at_z(parts, 1.45), 0)
end)

T.test("dividers: Y dividers fill every column, rotated west and east", function()
    local parts = L.build(cfg({x = 2, bottom = "Hollow", hollow = true, div_y = {20.75}}))
    local f = fill_sides(parts)
    T.eq(#f, 8)
    T.eq(f[1].rot, 270); T.near(f[1].at[1], 0)
    T.eq(f[2].rot, 90); T.near(f[2].at[1], 41.5)
    T.eq(#cube_at_z(parts, 1.45), 2)
end)

T.test("dividers: solid dividers start on the floor and have no fills", function()
    local parts = L.build(cfg({div_x = {20.75}}))
    T.eq(#fill_sides(parts), 0)
    local found = false
    for _, p in ipairs(parts) do
        if p.shape == "cube" and math.abs(p.size[1] - 0.8) < 1e-9 then
            found = true; T.near(p.at[3], 7.0); T.near(p.size[3], 14.0)
        end
    end
    T.truthy(found, "divider cube missing")
end)

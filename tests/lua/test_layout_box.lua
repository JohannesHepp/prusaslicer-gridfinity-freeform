local T = require("t")
local L = require("gf_layout_box")

local function cfg(over)
    local c = {G = 42.0, x = 1, y = 1, height = 25.4, bottom = "Solid", hollow = false, t = 1.5, lip = "Standard"}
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

T.test("layout: solid walls start on the floor and reach the lip base", function()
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
    local parts = L.build(cfg({height = 11.4}))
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

T.test("layout: lip None keeps full height with plain walls", function()
    local parts = L.build(cfg({lip = "None"}))
    local cubes, max_top = 0, 0
    for _, p in ipairs(parts) do
        if p.shape == "cube" and p.size[3] > 3 then
            cubes = cubes + 1
            T.near(p.at[3] + p.size[3], 25.4)
        end
        if p.file and p.file:find("tube_", 1, true) then
            local len = p.file:find("_h7.stl", 1, true) and 7 or 2.25
            T.truthy(p.at[3] + len <= 25.4 + 1e-9, "tube within top")
            if p.at[3] + len > max_top then max_top = p.at[3] + len end
        end
    end
    T.truthy(cubes >= 4, "wall cubes present")
    T.near(max_top, 25.4)
    T.eq(count(parts, function(p) return p.file and p.file:find("lip_", 1, true) end), 0)
end)

T.test("layout: lip None on a Z=1 solid bin still gets walls", function()
    local parts = L.build(cfg({lip = "None", height = 11.4}))
    T.truthy(count(parts, with_file("tube_t1.5_h2.25.stl")) >= 1, "has 2.25 tubes")
    local n = 0
    for _, p in ipairs(parts) do
        if p.shape == "cube" and p.size[3] > 3 then
            n = n + 1
            T.near(p.at[3], 7); T.near(p.at[3] + p.size[3], 11.4)
        end
    end
    T.truthy(n >= 4, "wall cubes present")
end)

T.test("layout: free height places the lip base at height - 4.4", function()
    local parts = L.build(cfg({height = 20}))
    local cubes, lips = 0, 0
    for _, p in ipairs(parts) do
        if p.shape == "cube" and p.size[3] > 3 then
            cubes = cubes + 1
            T.near(p.at[3] + p.size[3], 15.6)
        end
        if p.file and p.file:find("lip_", 1, true) then
            lips = lips + 1
            T.near(p.at[3], 15.6)
        end
    end
    T.truthy(cubes >= 4, "wall cubes present")
    T.truthy(lips > 0, "lip pieces present")
end)

T.test("layout: very short solid wall uses one underhanging corner tube", function()
    local parts = L.build(cfg({lip = "None", height = 8}))
    T.eq(count(parts, function(p) return p.file and p.file:find("tube_", 1, true) end), 4)
    for _, p in ipairs(parts) do
        if p.file and p.file:find("tube_", 1, true) then
            T.eq(p.file, "assets/tube_t1.5_h2.25.stl")
            T.near(p.at[3], 5.75)
        end
        if p.shape == "cube" and p.size[3] > 0.5 and p.size[3] < 3 and p.at[3] > 6 then
            T.near(p.at[3], 7); T.near(p.at[3] + p.size[3], 8)
        end
    end
end)

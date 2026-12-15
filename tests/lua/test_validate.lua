local T = require("t")
local V = require("gf_validate")

local function opts(over)
    local o = {name = "My bin", grid_size = 42.0, x_units = 2, y_units = 2, height = 25.4, hollow = false,
               wall = 1.5, lip = true}
    for k, v in pairs(over or {}) do o[k] = v end
    return o
end

T.test("validate: defaults are accepted", function()
    local cfg, e = V.box(opts())
    T.eq(#e, 0, table.concat(e, "; "))
    T.eq(cfg.G, 42.0); T.eq(cfg.x, 2); T.eq(cfg.t, 1.5); T.eq(cfg.hollow, false)
    T.eq(cfg.name, "My bin")
end)

T.test("validate: empty name falls back to the default", function()
    local cfg, e = V.box(opts({name = "   "}))
    T.eq(#e, 0, table.concat(e, "; "))
    T.eq(cfg.name, "Gridfinity bin")
end)

T.test("validate: overlong name is rejected", function()
    local _, e = V.box(opts({name = string.rep("a", 81)}))
    T.contains(e, "Name must be at most 80")
end)

T.test("validate: custom grid size is accepted", function()
    local cfg, e = V.box(opts({grid_size = 36.0}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(cfg.G, 36.0)
end)

T.test("validate: grid size range", function()
    local _, e = V.box(opts({grid_size = 15.0}))
    T.contains(e, "Grid size")
end)

T.test("validate: bad unit counts and thickness are reported together", function()
    local _, e = V.box(opts({x_units = 0, wall = 1.55}))
    T.contains(e, "Width"); T.contains(e, "0.1 mm steps")
end)

T.test("validate: Standard lip needs at least 11.4 mm", function()
    local _, e = V.box(opts({height = 11.3}))
    T.contains(e, "at least 11.4 mm with a stacking lip")
end)

T.test("validate: None lip accepts 11.3 mm", function()
    local _, e = V.box(opts({height = 11.3, lip = false}))
    T.eq(#e, 0, table.concat(e, "; "))
end)

T.test("validate: None lip needs at least 7.0 mm", function()
    local _, e = V.box(opts({height = 6.9, lip = false}))
    T.contains(e, "at least 7.0")
end)

T.test("validate: height above 300 is rejected", function()
    local _, e = V.box(opts({height = 301}))
    T.contains(e, "at most 300")
end)

T.test("validate: hollow bottom", function()
    local cfg, e = V.box(opts({hollow = true}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(cfg.hollow, true)
    local _, e2 = V.box(opts({hollow = "Hollow"}))
    T.contains(e2, "Hollow bottom must be true or false")
end)

T.test("validate: wall above 2.0 is rejected", function()
    local _, e = V.box(opts({wall = 2.1}))
    T.contains(e, "from 0.8 to 2.0")
end)

T.test("validate: wall below 0.8 is rejected", function()
    local _, e = V.box(opts({wall = 0.7}))
    T.contains(e, "from 0.8 to 2.0")
end)

T.test("validate: wall with float noise is rounded", function()
    local cfg, e = V.box(opts({wall = 1.2000000001}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(cfg.t, 1.2)
end)

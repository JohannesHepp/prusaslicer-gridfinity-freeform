local T = require("t")
local V = require("gf_validate")

local function opts(over)
    local o = {grid_size = 42.0, x_units = 2, y_units = 2, z_units = 3, bottom = "Solid", wall = "1.5",
               inner_wall = 0.8, lip = "Standard", magnets = "None", magnet_d = 6.2, magnet_h = 2.1,
               screws = "None", dividers_x = 0, dividers_y = 0, positions_x = "", positions_y = ""}
    for k, v in pairs(over or {}) do o[k] = v end
    return o
end

T.test("validate: defaults are accepted", function()
    local cfg, e = V.box(opts())
    T.eq(#e, 0, table.concat(e, "; "))
    T.eq(cfg.G, 42.0); T.eq(cfg.x, 2); T.eq(cfg.t, 1.5); T.eq(cfg.hollow, false)
    T.eq(cfg.screw_depth, 6.0); T.eq(#cfg.div_x, 0)
end)

T.test("validate: custom grid size is accepted", function()
    local cfg, e = V.box(opts({grid_size = 36.0, magnets = "Standard"}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(cfg.G, 36.0)
end)

T.test("validate: grid size range", function()
    local _, e = V.box(opts({grid_size = 15.0}))
    T.contains(e, "Grid size")
end)

T.test("validate: grid too small for the magnets", function()
    local _, e = V.box(opts({grid_size = 22.0, magnets = "Standard"}))
    T.contains(e, "too small for")
end)

T.test("validate: hollow caps screw depth at the shell", function()
    local cfg, e = V.box(opts({bottom = "Hollow"}))
    T.eq(#e, 0); T.near(cfg.screw_depth, 3.25)
end)

T.test("validate: bad unit counts and thickness are reported together", function()
    local _, e = V.box(opts({x_units = 0, wall = "1.55"}))
    T.contains(e, "X units"); T.contains(e, "Outer wall thickness")
end)

T.test("validate: inner wall range", function()
    local _, e = V.box(opts({inner_wall = 0.2}))
    T.contains(e, "Inner wall thickness")
end)

T.test("validate: hollow rejects magnets that do not fit the shell", function()
    local _, e = V.box(opts({bottom = "Hollow", magnets = "Standard", magnet_d = 8.0, magnet_h = 3.5}))
    T.contains(e, "Magnet diameter"); T.contains(e, "Magnet height")
end)

T.test("validate: default magnets fit a hollow 1.5 mm shell", function()
    local _, e = V.box(opts({bottom = "Hollow", magnets = "Standard"}))
    T.eq(#e, 0, table.concat(e, "; "))
end)

T.test("validate: divider position parsing", function()
    local _, e = V.box(opts({positions_x = "0.3, abc, 2"}))
    T.contains(e, "0.25"); T.contains(e, "'abc'"); T.contains(e, "less than 2")
end)

T.test("validate: explicit positions become coordinates", function()
    local cfg, e = V.box(opts({positions_x = "0.5, 1.5"}))
    T.eq(#e, 0); T.near(cfg.div_x[1], 20.75); T.near(cfg.div_x[2], 62.75)
end)

T.test("validate: solid 1-unit-tall bins cannot have dividers", function()
    local _, e = V.box(opts({z_units = 1, dividers_x = 1}))
    T.contains(e, "at least 2 Z units")
end)

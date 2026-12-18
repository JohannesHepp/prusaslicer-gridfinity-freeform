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

-- Baseplate ---------------------------------------------------------------------------------------

local MODES = require("gf_spec").SIZE_MODES or {{}, {}, {}}
local NONE, PAD, CUT = MODES[1].label, MODES[2].label, MODES[3].label
local NIL = {}   -- marks an option the dialog left out

local function plate_opts(over)
    local o = {name = "Gridfinity baseplate", grid_size = 42.0, x_units = 2, y_units = 2, size_mode = NONE,
               total_x = 0.0, total_y = 0.0, align_x = 0, align_y = 0}
    for k, v in pairs(over or {}) do
        if v == NIL then o[k] = nil else o[k] = v end
    end
    return o
end

local function axis(a, n, lo, hi, size)
    T.eq(a.n, n); T.near(a.lo, lo); T.near(a.hi, hi); T.near(a.size, size)
end

T.test("baseplate: size choices have the agreed texts", function()
    T.eq(NONE, "No custom size: fields below are ignored")
    T.eq(PAD, "Custom size, padding: solid edge fills the rest")
    T.eq(CUT, "Custom size, cut: partial cells fill the rest")
end)

T.test("baseplate: units without a custom size", function()
    local c, e = V.baseplate(plate_opts({x_units = 3}))
    T.eq(#e, 0, table.concat(e, "; "))
    T.eq(c.mode, "none"); T.eq(c.name, "Gridfinity baseplate"); T.eq(c.G, 42.0)
    axis(c.x, 3, 0, 0, 126); axis(c.y, 2, 0, 0, 84)
end)

T.test("baseplate: alignment splits the rest", function()
    local want = {[-1] = {0, 10}, [0] = {5, 5}, [1] = {10, 0}}
    for a, r in pairs(want) do
        local c, e = V.baseplate(plate_opts({size_mode = PAD, total_x = 94, total_y = 84, align_x = a}))
        T.eq(#e, 0, table.concat(e, "; ")); T.eq(c.mode, "padding")
        axis(c.x, 2, r[1], r[2], 94); axis(c.y, 2, 0, 0, 84)
    end
end)

T.test("baseplate: totals just off a whole multiple", function()
    local c, e = V.baseplate(plate_opts({size_mode = CUT, total_x = 84.05, total_y = 83.95, align_y = -1}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(c.mode, "cut")
    axis(c.x, 2, 0, 0, 84); axis(c.y, 1, 0, 41.95, 83.95)
end)

T.test("baseplate: a rest of exactly 0.1 mm is kept despite rounding", function()
    local c = V.baseplate(plate_opts({size_mode = CUT, total_x = 84.1, total_y = 84}))
    axis(c.x, 2, 0.05, 0.05, 84.1)
end)

T.test("baseplate: ten full cells plus a rest are allowed", function()
    local c, e = V.baseplate(plate_opts({size_mode = CUT, total_x = 461, total_y = 420}))
    T.eq(#e, 0, table.concat(e, "; "))
    axis(c.x, 10, 20.5, 20.5, 461); axis(c.y, 10, 0, 0, 420)
end)

T.test("baseplate: missing size choice means no custom size", function()
    local c, e = V.baseplate(plate_opts({size_mode = NIL}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(c.mode, "none")
end)

T.test("baseplate: empty name falls back to the default", function()
    local c, e = V.baseplate(plate_opts({name = "  "}))
    T.eq(#e, 0, table.concat(e, "; ")); T.eq(c.name, "Gridfinity baseplate")
end)

local function rejects(over, ...)
    local _, e = V.baseplate(plate_opts(over))
    local want = {...}
    T.eq(#e, #want, "errors: " .. table.concat(e, " | "))
    for _, w in ipairs(want) do T.contains(e, w) end
end

T.test("baseplate: fields the size choice doesn't use are ignored", function()
    rejects({total_x = NIL, total_y = -5, align_x = 7, align_y = NIL})
    rejects({size_mode = PAD, total_x = 94, total_y = 94, x_units = 0, y_units = NIL})
end)

T.test("baseplate: a custom size needs both totals", function()
    local missing = "Total depth must be filled in for a custom size"
    for _, v in ipairs({0, NIL, -3, 0 / 0}) do rejects({size_mode = PAD, total_x = 94, total_y = v}, missing) end
    rejects({size_mode = CUT, total_x = 0, total_y = 94}, "Total width must be filled in for a custom size")
end)

T.test("baseplate: totals out of range are rejected", function()
    rejects({size_mode = CUT, total_x = 41, total_y = 94}, "Total width must be at least one grid size (42 mm)")
    rejects({size_mode = CUT, total_x = 462, total_y = 94}, "Total width must be at most 10 full cells")
    rejects({size_mode = CUT, total_x = math.huge, total_y = 94}, "Total width must be at most 10 full cells")
end)

T.test("baseplate: other bad settings are rejected", function()
    rejects({size_mode = CUT, total_x = 94, total_y = 94, align_x = 2}, "Align X must be a whole number from -1 to 1")
    rejects({size_mode = CUT, total_x = 94, total_y = 94, align_y = -2}, "Align Y must be a whole number from -1 to 1")
    rejects({size_mode = "Padding"}, "Unknown custom size choice")
    rejects({x_units = 11, y_units = 0}, "Width must be a whole number from 1 to 10", "Depth must be a whole number from 1 to 10")
    rejects({name = string.rep("a", 81)}, "Name must be at most 80 characters")
end)

T.test("baseplate: all problems are reported together", function()
    rejects({grid_size = 10, size_mode = PAD}, "Grid size", "Total width must be filled in", "Total depth must be filled in")
end)

-- Lid ---------------------------------------------------------------------------------------------

local LS = require("gf_spec")
local BOTTOMS, GRIDS = LS.LID_BOTTOMS or {{}, {}}, LS.LID_GRIDS or {{}, {}}

local function lid_opts(over)
    local o = {name = "Gridfinity lid", grid_size = 42.0, x_units = 2, y_units = 2, bottom = BOTTOMS[1].label,
               wall = 1.5, grid = GRIDS[1].label, text = "", font = (LS.LID_FONTS or {{}})[1].label,
               weight = (LS.LID_WEIGHTS or {{}})[1].label, letter_h = 8, text_h = 1}
    for k, v in pairs(over or {}) do
        if v == NIL then o[k] = nil else o[k] = v end
    end
    return o
end

local function lid_rejects(over, ...)
    local _, e = V.lid(lid_opts(over))
    local want = {...}
    T.eq(#e, #want, "errors: " .. table.concat(e, " | "))
    for _, w in ipairs(want) do T.contains(e, w) end
end

T.test("lid: dropdown entries have the agreed texts", function()
    T.eq(BOTTOMS[1].label, "Filled bottom"); T.eq(BOTTOMS[2].label, "Hollow bottom (saves material)")
    T.eq(GRIDS[1].label, "With grid: one foot per cell")
    T.eq(GRIDS[2].label, "Without grid: one foot for the whole lid")
end)

T.test("lid: defaults are accepted", function()
    local cfg, e = V.lid(lid_opts())
    T.eq(#e, 0, table.concat(e, " | "))
    T.eq(cfg.name, "Gridfinity lid"); T.eq(cfg.G, 42.0); T.eq(cfg.x, 2); T.eq(cfg.y, 2)
    T.eq(cfg.hollow, false); T.eq(cfg.grid, true); T.eq(cfg.t, nil)
end)

T.test("lid: entry 2 of each dropdown", function()
    local cfg, e = V.lid(lid_opts({bottom = BOTTOMS[2].label, grid = GRIDS[2].label}))
    T.eq(#e, 0, table.concat(e, " | "))
    T.eq(cfg.hollow, true); T.near(cfg.t, 1.5); T.eq(cfg.grid, false)
end)

T.test("lid: missing dropdowns mean entry 1", function()
    local cfg, e = V.lid(lid_opts({bottom = NIL, grid = NIL}))
    T.eq(#e, 0, table.concat(e, " | "))
    T.eq(cfg.hollow, false); T.eq(cfg.grid, true)
end)

T.test("lid: unknown dropdown values are rejected", function()
    lid_rejects({bottom = "Hollow"}, "Unknown bottom choice")
    lid_rejects({grid = "No grid"}, "Unknown grid choice")
end)

T.test("lid: wall is ignored when filled", function()
    lid_rejects({wall = 5.0})
    lid_rejects({wall = NIL})
end)

T.test("lid: wall is checked when hollow", function()
    lid_rejects({bottom = BOTTOMS[2].label, wall = 5.0}, "Wall thickness must be from 0.8 to 2.0 mm")
    lid_rejects({bottom = BOTTOMS[2].label, wall = 1.55}, "Wall thickness must be in 0.1 mm steps")
end)

T.test("lid: empty name falls back to the default", function()
    local cfg = V.lid(lid_opts({name = "  "}))
    T.eq(cfg.name, "Gridfinity lid")
end)

T.test("lid: all problems are reported together", function()
    lid_rejects({grid_size = 10, x_units = 0, bottom = BOTTOMS[2].label, wall = 3},
        "Grid size", "Width must be a whole number from 1 to 10", "Wall thickness must be from 0.8 to 2.0 mm")
end)

-- Lid text ----------------------------------------------------------------------------------------

T.test("lid text: font and weight entries have the agreed texts", function()
    local fams = {"Arial", "Arial Black", "Times New Roman", "Courier New", "Georgia", "Verdana",
                  "Trebuchet MS", "Impact", "Comic Sans MS", "Tahoma"}
    T.eq(#LS.LID_FONTS, #fams)
    for i, f in ipairs(fams) do T.eq(LS.LID_FONTS[i].id, f); T.eq(LS.LID_FONTS[i].label, "Font: " .. f) end
    T.eq(LS.LID_WEIGHTS[1].label, "Regular text"); T.eq(LS.LID_WEIGHTS[2].label, "Bold text (thickened)")
end)

T.test("lid text: empty or blank text means no text and skips the text checks", function()
    for _, s in ipairs({"", "   ", NIL}) do
        local cfg, e = V.lid(lid_opts({text = s, letter_h = 0, text_h = 99, font = "x"}))
        T.eq(#e, 0, table.concat(e, " | ")); T.eq(cfg.text, nil); T.eq(cfg.font, nil)
    end
end)

T.test("lid text: accepted text is trimmed and carries its settings", function()
    local cfg, e = V.lid(lid_opts({text = "  Screws M3 ", font = LS.LID_FONTS[8].label,
                                   weight = LS.LID_WEIGHTS[2].label, letter_h = 12, text_h = 0.6}))
    T.eq(#e, 0, table.concat(e, " | "))
    T.eq(cfg.text, "Screws M3"); T.eq(cfg.font, "Impact"); T.eq(cfg.bold, true)
    T.eq(cfg.letter_h, 12); T.eq(cfg.text_h, 0.6)
end)

T.test("lid text: missing font and weight mean entry 1", function()
    local cfg = V.lid(lid_opts({text = "A", font = NIL, weight = NIL}))
    T.eq(cfg.font, "Arial"); T.eq(cfg.bold, false)
end)

T.test("lid text: height limits", function()
    T.eq(#select(2, V.lid(lid_opts({text = "A", letter_h = 3, text_h = 0.2}))), 0)
    T.eq(#select(2, V.lid(lid_opts({text = "A", letter_h = 40, text_h = 5}))), 0)
    lid_rejects({text = "A", letter_h = 2.9}, "Letter height must be from 3 to 40 mm")
    lid_rejects({text = "A", letter_h = 0 / 0}, "Letter height must be from 3 to 40 mm")
    lid_rejects({text = "A", text_h = 5.1}, "Text height must be from 0.2 to 5 mm")
end)

T.test("lid text: stale dropdown values are rejected", function()
    lid_rejects({text = "A", font = "Font: Helvetica"}, "Unknown font choice")
    lid_rejects({text = "A", weight = "Italic"}, "Unknown weight choice")
end)

T.test("lid text: hollow with grid is rejected, hollow without grid accepted", function()
    lid_rejects({text = "A", bottom = BOTTOMS[2].label}, "Text needs a filled lid or a hollow lid without grid")
    local _, e = V.lid(lid_opts({text = "A", bottom = BOTTOMS[2].label, grid = GRIDS[2].label}))
    T.eq(#e, 0, table.concat(e, " | "))
end)

local T = require("t")
local fake = require("fake_api")
local S = require("gf_spec")
local text_width = require("label_width").text_width

local function load_file(file, api)
    local env = setmetatable({api = api, VolumeType = fake.VolumeType}, {__index = _G})
    assert(loadfile("plugin/de.johanneshepp.gridfinity-freeform/" .. file, "t", env))()
    return env
end

local function load_command(api) return load_file("lid.lua", api) end

local function options(info, over)
    local o = {}
    for _, p in ipairs(info.params) do o[p.name] = p.default end
    for k, v in pairs(over or {}) do o[k] = v end
    return o
end

T.test("lid command: dialog fields, types and defaults", function()
    local info = load_command(fake.new()).info
    T.eq(info.id, "de.johanneshepp.gridfinity-freeform.lid")
    T.eq(info.type, "project.plugin")
    T.eq(info.title, "Gridfinity Lid"); T.eq(info.menu, "Gridfinity Freeform/Lid")
    local want = {
        {"name", "Name", "string", "Gridfinity lid"}, {"grid_size", "Grid size (mm)", "float", 42.0},
        {"x_units", "Width (grid units)", "int", 2}, {"y_units", "Depth (grid units)", "int", 2},
        {"bottom", "Bottom", "combobox", S.LID_BOTTOMS[1].label},
        {"wall", "Wall 0.8–2.0 (mm)", "float", 1.5},
        {"grid", "Grid", "combobox", S.LID_GRIDS[1].label},
        {"text", "Text", "string", ""},
        {"font", "Font", "combobox", S.LID_FONTS[1].label},
        {"weight", "Weight", "combobox", S.LID_WEIGHTS[1].label},
        {"letter_h", "Letter height (mm)", "float", 8},
        {"text_h", "Text height (mm)", "float", 1},
    }
    T.eq(#info.params, #want)
    for i, w in ipairs(want) do
        local p = info.params[i]
        T.eq(p.name, w[1]); T.eq(p.label:sub(1, #w[2]), w[2]); T.eq(p.type, w[3]); T.eq(p.default, w[4])
    end
end)

T.test("lid command: dropdown entries match gf_spec", function()
    local params = load_command(fake.new()).info.params
    for _, d in ipairs({{params[5], S.LID_BOTTOMS}, {params[7], S.LID_GRIDS}, {params[9], S.LID_FONTS},
                        {params[10], S.LID_WEIGHTS}}) do
        T.eq(#d[1].allowed_values, #d[2])
        for i, entry in ipairs(d[2]) do T.eq(d[1].allowed_values[i], entry.label) end
    end
end)

local function label_widths(info)
    local lo, hi = math.huge, 0
    for _, p in ipairs(info.params) do
        if p.type ~= "combobox" and p.type ~= "bool" then
            local w = text_width(p.label)
            lo, hi = math.min(lo, w), math.max(hi, w)
        end
    end
    return lo, hi
end

T.test("lid command: inputs are as wide as in the Box dialog", function()
    local lo, hi = label_widths(load_command(fake.new()).info)
    local box_lo, box_hi = label_widths(load_file("box.lua").info)
    local spread = math.max(hi, box_hi) - math.min(lo, box_lo)
    T.truthy(spread <= 200, "label widths differ by " .. spread .. " units")
end)

T.test("lid command: defaults produce one lid", function()
    local api, log = fake.new()
    local env = load_command(api)
    env.execute(options(env.info))
    T.truthy(log.added, "add_object not called")
    T.eq(log.added.name, "Gridfinity lid")
    for _, f in ipairs(log.loads) do
        T.truthy(not f:find("tube_", 1, true) and not f:find("lip_", 1, true), "wall or lip piece: " .. f)
    end
end)

T.test("lid command: errors raise before touching the project", function()
    local api, log = fake.new()
    local env = load_command(api)
    local ok, err = pcall(env.execute, options(env.info, {x_units = 0}))
    T.eq(ok, false)
    T.eq(tostring(err):sub(1, 16), "Gridfinity Lid: ")
    T.eq(log.added, nil)
end)

T.test("lid command: text adds solid volumes on top", function()
    local plain_api, plain = fake.new()
    local plain_env = load_command(plain_api)
    plain_env.execute(options(plain_env.info))
    local api, log = fake.new()
    local env = load_command(api)
    env.execute(options(env.info, {text = "M3", weight = "Bold text (thickened)"}))
    T.eq(#log.added.other_volumes, #plain.added.other_volumes + 9)
end)

T.test("lid command: text that doesn't fit raises before touching the project", function()
    local api, log = fake.new()
    local env = load_command(api)
    local ok, err = pcall(env.execute, options(env.info, {x_units = 1, y_units = 1, text = string.rep("W", 20)}))
    T.eq(ok, false); T.eq(tostring(err):sub(1, 24), "Gridfinity Lid: Text is "); T.eq(log.added, nil)
end)

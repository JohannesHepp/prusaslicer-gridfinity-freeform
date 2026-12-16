local T = require("t")
local fake = require("fake_api")
local S = require("gf_spec")
local text_width = require("label_width").text_width

local function load_file(file, api)
    local env = setmetatable({api = api, VolumeType = fake.VolumeType}, {__index = _G})
    assert(loadfile("plugin/de.johanneshepp.ultimate-gridfinity/" .. file, "t", env))()
    return env
end

local function load_command(api) return load_file("baseplate.lua", api) end

local function options(info, over)
    local o = {}
    for _, p in ipairs(info.params) do o[p.name] = p.default end
    for k, v in pairs(over or {}) do o[k] = v end
    return o
end

T.test("baseplate command: dialog fields, types and defaults", function()
    local info = load_command(fake.new()).info
    T.eq(info.id, "de.johanneshepp.ultimate-gridfinity.baseplate")
    T.eq(info.type, "project.plugin")
    T.eq(info.title, "Gridfinity Baseplate"); T.eq(info.menu, "Ultimate Gridfinity/Baseplate")
    local want = {
        {"name", "Name", "string", "Gridfinity baseplate"}, {"grid_size", "Grid size (mm)", "float", 42.0},
        {"x_units", "Width (grid units)", "int", 2}, {"y_units", "Depth (grid units)", "int", 2},
        {"size_mode", "Custom size", "combobox", S.SIZE_MODES[1].label},
        {"total_x", "Total width (mm)", "float", 0.0}, {"total_y", "Total depth (mm)", "float", 0.0},
        {"align_x", "Align X (-1, 0, 1)", "int", 0}, {"align_y", "Align Y (-1, 0, 1)", "int", 0},
    }
    T.eq(#info.params, #want)
    for i, w in ipairs(want) do
        local p = info.params[i]
        T.eq(p.name, w[1]); T.eq(p.label:sub(1, #w[2]), w[2]); T.eq(p.type, w[3]); T.eq(p.default, w[4])
    end
end)

T.test("baseplate command: dropdown entries match gf_spec", function()
    local values = load_command(fake.new()).info.params[5].allowed_values
    T.eq(#values, #S.SIZE_MODES)
    for i, m in ipairs(S.SIZE_MODES) do T.eq(values[i], m.label) end
end)

-- The dropdown has no drawn label and the Box's toggles have theirs on the right, so neither counts.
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

T.test("baseplate command: input labels are equally wide so the inputs line up", function()
    local lo, hi = label_widths(load_command(fake.new()).info)
    T.truthy(hi - lo <= 100, "label widths differ by " .. (hi - lo) .. " units")
end)

T.test("baseplate command: inputs are as wide as in the Box dialog", function()
    local lo, hi = label_widths(load_command(fake.new()).info)
    local box_lo, box_hi = label_widths(load_file("box.lua").info)
    local spread = math.max(hi, box_hi) - math.min(lo, box_lo)
    T.truthy(spread <= 200, "label widths differ by " .. spread .. " units")   -- about one pixel
end)

T.test("baseplate command: defaults produce one plate", function()
    local api, log = fake.new()
    local env = load_command(api)
    env.execute(options(env.info))
    T.truthy(log.added, "add_object not called")
    T.eq(log.added.name, "Gridfinity baseplate")
    T.eq(#log.added.other_volumes, 19)
end)

T.test("baseplate command: padding adds trimmed corners", function()
    local api, log = fake.new()
    local env = load_command(api)
    env.execute(options(env.info, {size_mode = S.SIZE_MODES[2].label, total_x = 94, total_y = 94}))
    T.eq(#log.added.other_volumes, 35)
    local negative = 0
    for _, v in ipairs(log.added.other_volumes) do
        if v.type == fake.VolumeType.Negative then negative = negative + 1 end
    end
    T.eq(negative, 4)
end)

T.test("baseplate command: a missing total raises before touching the project", function()
    local api, log = fake.new()
    local env = load_command(api)
    local ok, err = pcall(env.execute, options(env.info, {size_mode = S.SIZE_MODES[2].label, total_x = 94}))
    T.eq(ok, false)
    T.eq(tostring(err):sub(1, 22), "Gridfinity Baseplate: ")
    T.truthy(tostring(err):find("Total depth", 1, true), tostring(err))
    T.eq(log.added, nil)
end)

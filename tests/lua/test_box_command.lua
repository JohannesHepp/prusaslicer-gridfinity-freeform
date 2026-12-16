local T = require("t")
local fake = require("fake_api")
local S = require("gf_spec")

local function load_command(api)
    local env = setmetatable({api = api, VolumeType = fake.VolumeType}, {__index = _G})
    local chunk = assert(loadfile("plugin/de.johanneshepp.ultimate-gridfinity/box.lua", "t", env))
    chunk()
    return env
end

local function defaults(info)
    local o = {}
    for _, p in ipairs(info.params) do o[p.name] = p.default end
    return o
end

T.test("box command: dialog has no combobox params", function()
    local env = load_command(fake.new())
    local by = {}
    for _, p in ipairs(env.info.params) do
        T.truthy(p.type ~= "combobox", "combobox param: " .. p.name)
        by[p.name] = p
    end
    T.eq(by.hollow.type, "bool"); T.eq(by.lip.type, "bool")
    T.eq(by.wall.type, "float"); T.eq(by.wall.default, 1.5)
    T.eq(env.info.params[1].name, "name")
    T.eq(env.info.params[2].name, "grid_size"); T.eq(env.info.params[2].default, 42.0)
    for _, p in ipairs(env.info.params) do
        T.truthy(p.name ~= "magnets" and p.name ~= "dividers_x", "removed param still present: " .. p.name)
    end
end)

-- Advance widths (2048 units/em) from Inter-Regular.ttf, PrusaSlicer's UI font.
local ADVANCE = {
    [" "] = 562, ["("] = 717, [")"] = 717, ["."] = 559, ["0"] = 1284, ["2"] = 1227, ["8"] = 1250,
    ["D"] = 1463, ["G"] = 1521, ["N"] = 1523, ["T"] = 1306, ["W"] = 2002, ["a"] = 1130, ["d"] = 1233,
    ["e"] = 1173, ["g"] = 1234, ["h"] = 1191, ["i"] = 480, ["l"] = 480, ["m"] = 1777, ["n"] = 1190,
    ["o"] = 1205, ["p"] = 1233, ["r"] = 746, ["s"] = 1057, ["t"] = 663, ["u"] = 1191, ["z"] = 1097,
    ["–"] = 1024,
    ["\u{2002}"] = 1024, ["\u{2003}"] = 2048, ["\u{2009}"] = 358, ["\u{200A}"] = 172,
}

local function text_width(s)
    local w = 0
    for _, c in utf8.codes(s) do
        local ch = utf8.char(c)
        w = w + assert(ADVANCE[ch], "no advance width for '" .. ch .. "' in " .. s)
    end
    return w
end

T.test("box command: input labels are equally wide so the inputs line up", function()
    local lo, hi = math.huge, 0
    for _, p in ipairs(load_command(fake.new()).info.params) do
        if p.type ~= "bool" then
            local w = text_width(p.label)
            lo, hi = math.min(lo, w), math.max(hi, w)
        end
    end
    T.truthy(hi - lo <= 100, "label widths differ by " .. (hi - lo) .. " units")
end)

T.test("box command: toggles come after all inputs", function()
    local seen = false
    for _, p in ipairs(load_command(fake.new()).info.params) do
        if p.type == "bool" then seen = true
        else T.truthy(not seen, p.name .. " comes after a toggle") end
    end
end)

T.test("box command: defaults produce one object", function()
    local api, log = fake.new()
    local env = load_command(api)
    env.execute(defaults(env.info))
    T.truthy(log.added, "add_object not called")
    T.truthy(#log.added.other_volumes > 10, "expected many volumes")
    T.eq(log.added.name, "Gridfinity bin")
end)

T.test("box command: invalid settings raise before touching the project", function()
    local api, log = fake.new()
    local env = load_command(api)
    local o = defaults(env.info)
    o.x_units = 0
    local ok, err = pcall(env.execute, o)
    T.eq(ok, false)
    T.truthy(tostring(err):find("Width", 1, true), tostring(err))
    T.eq(log.added, nil)
end)

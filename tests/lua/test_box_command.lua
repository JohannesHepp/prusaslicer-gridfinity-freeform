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

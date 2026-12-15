local T = require("t")
local fake = require("fake_api")
local emit = require("gf_emit")

local parts = {
    {shape = "stl", file = "assets/a.stl", at = {1, 2, 0}, rot = 0, role = "solid"},
    {shape = "stl", file = "assets/a.stl", at = {5, 2, 0}, rot = 0, role = "solid"},
    {shape = "stl", file = "assets/a.stl", at = {9, 2, 0}, rot = 90, role = "solid"},
    {shape = "cube", size = {1, 2, 3}, at = {0, 0, 4}, role = "solid"},
    {shape = "cylinder", r = 3.1, h = 2.11, at = {7, 7, -0.01}, role = "negative"},
}

T.test("emit: one object, main mesh baked, others translated", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, parts, 1, nil)
    local def = log.added
    T.truthy(def, "add_object not called")
    T.eq(def.mesh.moved[1], 1); T.eq(def.mesh.moved[2], 2)
    T.eq(#def.other_volumes, 4)
    T.eq(def.other_volumes[1].translate.x, 5)
    T.eq(def.other_volumes[3].mesh.desc, "cube:1,2,3")
    T.eq(def.other_volumes[3].translate.z, 4)
end)

T.test("emit: stl files load once plus a fresh main copy", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, parts, 1, nil)
    T.eq(#log.loads, 2)
    T.truthy(log.added.mesh ~= log.added.other_volumes[1].mesh, "main mesh must not be shared")
    T.truthy(log.added.other_volumes[1].mesh == log.added.other_volumes[2].mesh, "stl should be cached")
end)

T.test("emit: rotation sign, negatives and cylinder facets", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, parts, -1, nil)
    local v = log.added.other_volumes
    T.eq(v[2].rotate.z, -90)
    T.eq(v[1].rotate, nil)
    T.eq(v[4].type, fake.VolumeType.Negative)
    T.eq(v[1].type, nil)
    T.eq(v[4].mesh.desc, "cyl:3.1,2.11,2")
end)

T.test("emit: a cube can be the main volume", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, {{shape = "cube", size = {2, 2, 1}, at = {3, 4, 0}, role = "solid"}}, 1, nil)
    T.eq(log.added.mesh.desc, "cube:2,2,1"); T.eq(log.added.mesh.moved[1], 3)
end)

T.test("emit: rejects a rotated first part", function()
    local api = fake.new()
    local ok = pcall(emit.emit, api, fake.VolumeType, {{shape = "stl", file = "x", at = {0, 0, 0}, rot = 90,
                                                         role = "solid"}}, 1, nil)
    T.eq(ok, false)
end)

T.test("emit: name is passed to add_object when given", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, parts, 1, "Bin A")
    T.eq(log.added.name, "Bin A")
end)

T.test("emit: name key omitted when empty", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, parts, 1, "")
    T.eq(log.added.name, nil)
end)

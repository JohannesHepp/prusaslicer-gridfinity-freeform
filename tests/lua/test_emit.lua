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

-- Text ----------------------------------------------------------------------------------------------

local function base(over)
    local text = {shape = "text", role = "solid", text = "AB", font = "Impact", bold = false, letter_h = 7,
                  depth = 1, center = {50, 20}, z = 7, fit = {3, 3, 97, 37}}
    for k, v in pairs(over or {}) do text[k] = v end
    return {{shape = "cube", size = {100, 40, 7}, at = {0, 0, 0}, role = "solid"}, text}
end

T.test("emit: text is measured, sized and centred", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, base(), 1, nil)
    T.eq(log.emboss[1].text, "H"); T.eq(log.emboss[1].line_height, 10); T.eq(log.emboss[1].font.family, "Impact")
    T.near(log.emboss[2].line_height, 10); T.eq(log.emboss[2].depth, 1)   -- letter_h 7 = H height at 10
    local v = log.added.other_volumes[#log.added.other_volumes]
    -- bounds x 1..11, y -2..5: centre (6, 1.5) moves to (50, 20); z min 0 moves to 7
    T.near(v.translate.x, 44); T.near(v.translate.y, 18.5); T.near(v.translate.z, 7); T.eq(v.type, nil)
end)

T.test("emit: letter height scales the line height", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, base({letter_h = 14}), 1, nil)
    T.near(log.emboss[2].line_height, 20)
end)

T.test("emit: bold adds eight offset copies of the same mesh", function()
    local api, log = fake.new()
    emit.emit(api, fake.VolumeType, base({bold = true}), 1, nil)
    local vs = log.added.other_volumes; T.eq(#vs, 9)
    local r = 0.015 * 7
    T.near(vs[1].translate.x, 44); T.near(vs[1].translate.y, 18.5)         -- original first
    T.near(vs[2].translate.x - 44, r); T.near(vs[2].translate.y, 18.5)     -- 0°
    T.near(vs[4].translate.x, 44); T.near(vs[4].translate.y - 18.5, r)     -- 90°
    T.truthy(vs[9].mesh == vs[1].mesh, "copies share the mesh")
end)

T.test("emit: blank text raises instead of adding an empty volume", function()
    local api, log = fake.new()
    local ok, err = pcall(emit.emit, api, fake.VolumeType, base({text = "  "}), 1, nil)
    T.eq(ok, false); T.eq(err, "Text has no printable letters"); T.eq(log.added, nil)
end)

T.test("emit: text wider than the fit box is rejected", function()
    local api, log = fake.new()
    local ok, err = pcall(emit.emit, api, fake.VolumeType, base({text = string.rep("W", 30)}), 1, nil)
    T.eq(ok, false); T.eq(err, "Text is 150.0 × 7.0 mm but the lid has room for 94.0 × 34.0 mm")
    T.eq(log.added, nil)
end)

T.test("emit: bold growth counts toward the fit", function()
    local regular = pcall(emit.emit, (fake.new()), fake.VolumeType,
        base({text = string.rep("W", 18), fit = {0, 0, 90, 37}}), 1, nil)
    local bold = pcall(emit.emit, (fake.new()), fake.VolumeType,
        base({text = string.rep("W", 18), bold = true, fit = {0, 0, 90, 37}}), 1, nil)
    T.eq(regular, true); T.eq(bold, false)  -- 90 mm wide fits exactly; + 2 × 0.105 does not
end)

T.test("emit: a text part cannot be the main volume", function()
    local ok = pcall(emit.emit, (fake.new()), fake.VolumeType, {base()[2]}, 1, nil)
    T.eq(ok, false)
end)

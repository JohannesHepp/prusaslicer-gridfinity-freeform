-- Turn part descriptors into one PrusaSlicer object. The only file that calls the plugin api.
local M = {}

-- A text part (see gf_layout_lid.lua) -> its Solid volumes: the text sized so a capital "H" is
-- letter_h tall, centred on p.center by its measured outline, standing on z = p.z; for bold, plus
-- eight copies around it at radius BOLD_R * letter_h. Raises (plain message) when the text is empty
-- or doesn't fit p.fit: before add_object, as runs aren't transactional.
local function text_volumes(api, p)
    local S = require("gf_spec")
    local font = api.get_font(p.font)
    local ref = S.TEXT_REF_LINE_H
    local hb = api.emboss_text{font = font, text = "H", depth = p.depth, line_height = ref}:bounds()
    local cap = hb.max_y - hb.min_y
    assert(cap > 0, "font has no letter H")
    local mesh = api.emboss_text{font = font, text = p.text, depth = p.depth,
        line_height = ref * p.letter_h / cap}
    local b = mesh:bounds()
    local w, h = b.max_x - b.min_x, b.max_y - b.min_y
    -- An empty volume crashes PrusaSlicer (spike, 2026-12-18).
    if w <= 0 or h <= 0 then error("Text has no printable letters", 0) end
    local r = p.bold and S.BOLD_R * p.letter_h or 0
    local fw, fh = p.fit[3] - p.fit[1], p.fit[4] - p.fit[2]
    if w + 2 * r > fw + 1e-9 or h + 2 * r > fh + 1e-9 then
        error(string.format("Text is %.1f × %.1f mm but the lid has room for %.1f × %.1f mm",
            w + 2 * r, h + 2 * r, fw, fh), 0)
    end
    local x = p.center[1] - (b.min_x + b.max_x) / 2
    local y = p.center[2] - (b.min_y + b.max_y) / 2
    local z = p.z - b.min_z
    local vols = {{mesh = mesh, translate = {x = x, y = y, z = z}}}
    if r > 0 then
        for k = 0, 7 do
            local a = k * math.pi / 4
            vols[#vols + 1] = {mesh = mesh, translate = {x = x + r * math.cos(a), y = y + r * math.sin(a), z = z}}
        end
    end
    return vols
end

function M.emit(api, volume_type, parts, rot_sign, name)
    assert(#parts > 0, "no parts to emit")
    local main = parts[1]
    assert(main.role == "solid" and (main.rot or 0) == 0, "the first part must be an unrotated solid")
    assert(main.shape ~= "text", "the first part can't be text")

    -- Text is measured and checked before anything is built or added.
    local texts = {}
    for k = 2, #parts do
        if parts[k].shape == "text" then texts[k] = text_volumes(api, parts[k]) end
    end

    local stl_cache = {}
    local function mesh_for(p, fresh)
        if p.shape == "stl" then
            if fresh then return api.load_stl(p.file) end
            if not stl_cache[p.file] then stl_cache[p.file] = api.load_stl(p.file) end
            return stl_cache[p.file]
        elseif p.shape == "cube" then
            return api.make_cube(p.size[1], p.size[2], p.size[3])
        elseif p.shape == "cylinder" then
            return api.make_cylinder(p.r, p.h, 2)
        end
        error("unknown part shape: " .. tostring(p.shape))
    end

    -- The main volume's own placement is not reliably honoured, so bake it into a private mesh copy.
    local main_mesh = mesh_for(main, true)
    main_mesh:translate(main.at[1], main.at[2], main.at[3])

    local volumes = {}
    for k = 2, #parts do
        local p = parts[k]
        if texts[k] then
            for _, tv in ipairs(texts[k]) do volumes[#volumes + 1] = tv end
        else
            local v = {mesh = mesh_for(p, false), translate = {x = p.at[1], y = p.at[2], z = p.at[3]}}
            if (p.rot or 0) ~= 0 then v.rotate = {z = rot_sign * p.rot} end
            if p.role == "negative" then v.type = volume_type.Negative end
            volumes[#volumes + 1] = v
        end
    end
    local def = {mesh = main_mesh, other_volumes = volumes}
    if type(name) == "string" and name ~= "" then def.name = name end
    return api.project:add_object(def)
end

return M

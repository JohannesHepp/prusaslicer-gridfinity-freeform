-- Turn part descriptors into one PrusaSlicer object. The only file that calls the plugin api.
local M = {}

function M.emit(api, volume_type, parts, rot_sign, name)
    assert(#parts > 0, "no parts to emit")
    local main = parts[1]
    assert(main.role == "solid" and (main.rot or 0) == 0, "the first part must be an unrotated solid")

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
        local v = {mesh = mesh_for(p, false), translate = {x = p.at[1], y = p.at[2], z = p.at[3]}}
        if (p.rot or 0) ~= 0 then v.rotate = {z = rot_sign * p.rot} end
        if p.role == "negative" then v.type = volume_type.Negative end
        volumes[#volumes + 1] = v
    end
    local def = {mesh = main_mesh, other_volumes = volumes}
    if type(name) == "string" and name ~= "" then def.name = name end
    return api.project:add_object(def)
end

return M

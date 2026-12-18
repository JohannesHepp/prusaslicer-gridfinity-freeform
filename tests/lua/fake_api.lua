-- Records what the plugin asks PrusaSlicer to do.
local M = {}

function M.new()
    local log = {loads = {}, added = nil, emboss = {}}
    local function mesh(desc)
        local m = {desc = desc, moved = nil}
        function m:translate(x, y, z) self.moved = {x, y, z} end
        return m
    end
    local api = {
        load_stl = function(file)
            log.loads[#log.loads + 1] = file
            return mesh("stl:" .. file)
        end,
        make_cube = function(a, b, c) return mesh(string.format("cube:%g,%g,%g", a, b, c)) end,
        make_cylinder = function(r, h, facet) return mesh(string.format("cyl:%g,%g,%g", r, h, facet)) end,
        project = {},
        get_font = function(name) return {family = name} end,
    }
    -- Text model: each character is 0.5 line heights wide; "H" is 0.7 line heights tall (-0.2 .. 0.5).
    -- Text without a visible character gives an empty mesh, as PrusaSlicer does.
    function api.emboss_text(o)
        log.emboss[#log.emboss + 1] = o
        local m = mesh("text:" .. o.text)
        local lh = o.line_height or 10
        local b = {min_x = 0, max_x = 0, min_y = 0, max_y = 0, min_z = 0, max_z = 0}
        if o.text:find("%S") then
            b = {min_x = 1, max_x = 1 + 0.5 * lh * #o.text, min_y = -0.2 * lh, max_y = 0.5 * lh,
                 min_z = 0, max_z = o.depth}
        end
        function m:bounds() return b end
        return m
    end
    function api.project:add_object(def)
        log.added = def
        return {type = 0}
    end
    return api, log
end

M.VolumeType = {Solid = 0, Negative = 1, Modifier = 2}

return M

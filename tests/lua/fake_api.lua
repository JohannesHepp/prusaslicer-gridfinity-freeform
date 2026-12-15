-- Records what the plugin asks PrusaSlicer to do.
local M = {}

function M.new()
    local log = {loads = {}, added = nil}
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
    }
    function api.project:add_object(def)
        log.added = def
        return {type = 0}
    end
    return api, log
end

M.VolumeType = {Solid = 0, Negative = 1, Modifier = 2}

return M

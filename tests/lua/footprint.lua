-- Which points of a baseplate's underside are solid, worked out from its part descriptors. This catches
-- pieces that are missing, misplaced or turned the wrong way.
local M = {}

local INNER_R = 4.0 - 2.85   -- opening radius of the corner pieces at z = 0

local function in_part(p, x, y)
    local dx, dy = x - p.at[1], y - p.at[2]
    if p.shape == "cube" then
        return dx >= 0 and dx <= p.size[1] and dy >= 0 and dy <= p.size[2]
    end
    local a = math.rad(-(p.rot or 0))
    local u, v = dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
    local r = math.sqrt(u * u + v * v)
    local file = p.file or ""
    local len = file:match("^assets/plate_run([%d.]+)%.stl$")
    if len then return u >= 0 and u <= tonumber(len) and v >= 0 and v <= 2.85 end
    len = file:match("^assets/plate_ridge_run([%d.]+)%.stl$")
    if len then return u >= 0 and u <= tonumber(len) and math.abs(v) <= 2.85 end
    local quadrant = u <= 0 and v <= 0
    if file == "assets/plate_corner.stl" then return quadrant and r >= INNER_R and r <= 4 end
    if file == "assets/plate_inner_corner.stl" then return quadrant and u >= -4 and v >= -4 and r >= INNER_R end
    if file == "assets/plate_trim_corner.stl" then return quadrant and u >= -5 and v >= -5 and r >= 4 end
    error("footprint: unknown part " .. tostring(p.shape) .. " " .. file)
end

function M.solid_at(parts, x, y)
    local solid = false
    for _, p in ipairs(parts) do
        if in_part(p, x, y) then
            if p.role == "negative" then return false end
            solid = true
        end
    end
    return solid
end

return M

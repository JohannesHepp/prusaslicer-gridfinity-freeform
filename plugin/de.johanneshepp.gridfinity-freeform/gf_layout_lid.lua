-- Lid layout: validated settings -> list of part descriptors (see gf_layout_box.lua). Pure data.
-- A lid is a box's bottom with no walls and no lip, so it seats in a matching box's stacking lip.
local M = {}

-- cfg: G, x, y, hollow, t (read only when hollow), grid (false = one foot for the whole lid).
function M.build(cfg)
    local parts = {}
    require("gf_layout_box").bottom(cfg, function(p) parts[#parts + 1] = p end)
    return parts
end

return M

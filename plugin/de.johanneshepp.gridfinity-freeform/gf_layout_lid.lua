-- Lid layout: validated settings -> list of part descriptors (see gf_layout_box.lua). Pure data.
-- A lid is a box's bottom with no walls and no lip, so it seats in a matching box's stacking lip.
local M = {}

-- cfg: G, x, y, hollow, t (read only when hollow), grid (false = one foot for the whole lid), and
-- optionally text, font, bold, letter_h, text_h (see gf_validate.lid).
function M.build(cfg)
    local S = require("gf_spec")
    local parts = {}
    require("gf_layout_box").bottom(cfg, function(p) parts[#parts + 1] = p end)
    if cfg.text then
        -- gf_emit measures, sizes and centres the text: a filled lid's flat top, or the floor of a
        -- hollow lid's one recess (validation keeps text off a hollow lid with grid).
        local W, D = S.outline(cfg.G, cfg.x), S.outline(cfg.G, cfg.y)
        local z = cfg.hollow and cfg.t or S.SOLID_FLOOR_TOP
        local m = cfg.hollow and (S.CORNER_MAX_INSET + cfg.t) or S.TEXT_MARGIN
        parts[#parts + 1] = {shape = "text", role = "solid", text = cfg.text, font = cfg.font, bold = cfg.bold,
            letter_h = cfg.letter_h, depth = cfg.text_h, center = {W / 2, D / 2}, z = z,
            fit = {m, m, W - m, D - m}}
    end
    return parts
end

return M

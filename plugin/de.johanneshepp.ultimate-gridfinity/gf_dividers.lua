-- Divider centre coordinates along one axis (bin coordinates, mm).
local M = {}

-- G: grid size; n: units along the axis; count: evenly spaced dividers; explicit: unit positions
-- (overrides count); t: outer wall thickness; hollow: bottom type is Hollow.
function M.positions(G, n, count, explicit, t, hollow)
    local S = require("gf_spec")
    local span = S.outline(G, n)
    local xs = {}
    if explicit then
        for _, u in ipairs(explicit) do xs[#xs + 1] = S.grid_line(G, u) end
    else
        for m = 1, count do xs[#xs + 1] = t + m * (span - 2 * t) / (count + 1) end
    end
    table.sort(xs)
    if hollow then
        for k, x in ipairs(xs) do
            local g = math.floor((x + S.CLEAR) / G + 0.5)
            local gx = S.grid_line(G, g)
            if math.abs(x - gx) < S.SNAP then
                if g == 0 or g == n then
                    return nil, string.format(
                        "divider at %.1f mm is within %.0f mm of the outer wall, which a hollow bottom does not support",
                        x, S.SNAP)
                end
                xs[k] = gx
            end
        end
    end
    return xs
end

return M

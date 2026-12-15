-- Cover a length with fixed-size pieces. Overlapping solids fuse when sliced, so the last piece
-- may overlap its neighbour instead of being shortened (the API cannot scale meshes).
local M = {}

-- lengths: piece lengths, longest first. Returns {{start=, len=}, ...} or nil, err.
function M.cover(L, lengths)
    if L <= 1e-9 then return {} end
    local shortest = lengths[#lengths]
    if L < shortest - 1e-9 then
        return nil, string.format("length %.2f mm is shorter than the shortest piece (%.2f mm)", L, shortest)
    end
    local out, pos = {}, 0
    while L - pos > 1e-9 do
        local remaining = L - pos
        local chosen
        for _, len in ipairs(lengths) do
            if len <= remaining + 1e-9 then chosen = len; break end
        end
        if chosen == nil then
            chosen = shortest
            pos = L - shortest
        end
        out[#out + 1] = {start = pos, len = chosen}
        pos = pos + chosen
    end
    return out
end

return M

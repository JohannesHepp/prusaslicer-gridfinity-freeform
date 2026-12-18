-- Measures dialog labels. PrusaSlicer gives each input the width its label leaves over, so labels of equal
-- width make equally wide inputs.
local M = {}

-- Advance widths (2048 units/em) from Inter-Regular.ttf, PrusaSlicer's UI font.
local ADVANCE = {
    [" "] = 562, ["("] = 717, [")"] = 717, [","] = 559, ["-"] = 928, ["."] = 559, ["0"] = 1284, ["1"] = 813,
    ["2"] = 1227, ["8"] = 1250, ["A"] = 1396, ["D"] = 1463, ["G"] = 1521, ["L"] = 1144, ["N"] = 1523, ["T"] = 1306,
    ["W"] = 2002, ["X"] = 1380, ["Y"] = 1374, ["a"] = 1130, ["d"] = 1233, ["e"] = 1173, ["g"] = 1234,
    ["h"] = 1191, ["i"] = 480, ["l"] = 480, ["m"] = 1777, ["n"] = 1190, ["o"] = 1205, ["p"] = 1233,
    ["r"] = 746, ["s"] = 1057, ["t"] = 663, ["u"] = 1191, ["w"] = 1646, ["x"] = 1100, ["z"] = 1097, ["–"] = 1024,
    ["\u{2002}"] = 1024, ["\u{2003}"] = 2048, ["\u{2009}"] = 358, ["\u{200A}"] = 172,
}

function M.text_width(s)
    local w = 0
    for _, c in utf8.codes(s) do
        local ch = utf8.char(c)
        w = w + assert(ADVANCE[ch], "no advance width for '" .. ch .. "' in " .. s)
    end
    return w
end

return M

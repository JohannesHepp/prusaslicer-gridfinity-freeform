local T = require("t")
local tile = require("gf_tile")
local RUNS = {42, 32, 16, 8, 4, 2}

T.test("tile: 34 mm side is 32 + 2", function()
    local s = tile.cover(34, RUNS)
    T.eq(#s, 2)
    T.eq(s[1].start, 0); T.eq(s[1].len, 32)
    T.eq(s[2].start, 32); T.eq(s[2].len, 2)
end)

T.test("tile: wall heights 7, 7, 2.25", function()
    local s = tile.cover(16.25, {7, 2.25})
    T.eq(#s, 3)
    T.eq(s[3].len, 2.25); T.near(s[3].start, 14)
end)

T.test("tile: remainder shorter than every piece overlaps the end", function()
    local s = tile.cover(43, RUNS)
    T.eq(#s, 2)
    T.eq(s[1].len, 42)
    T.near(s[2].start, 41); T.eq(s[2].len, 2)
end)

T.test("tile: zero length gives no pieces", function()
    T.eq(#tile.cover(0, {7, 2.25}), 0)
end)

T.test("tile: too short is an error", function()
    local s, err = tile.cover(1.5, RUNS)
    T.eq(s, nil)
    T.truthy(err:find("shorter", 1, true))
end)

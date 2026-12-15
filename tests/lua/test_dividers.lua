local T = require("t")
local D = require("gf_dividers")

T.test("dividers: one even divider in a 1x1 sits in the middle", function()
    local xs = D.positions(42, 1, 1, nil, 1.5, false)
    T.eq(#xs, 1); T.near(xs[1], 20.75)
end)

T.test("dividers: explicit unit position maps to grid coordinates", function()
    T.near(D.positions(42, 2, 0, {1}, 1.5, true)[1], 41.75)
    T.near(D.positions(36, 2, 0, {1}, 1.5, true)[1], 35.75)
end)

T.test("dividers: hollow snaps positions near a cell boundary onto the ridge", function()
    T.near(D.positions(42, 2, 0, {0.9}, 1.5, true)[1], 41.75)
    T.near(D.positions(42, 2, 0, {0.9}, 1.5, false)[1], 37.55)
end)

T.test("dividers: hollow rejects positions near the outer wall", function()
    local xs, err = D.positions(42, 1, 0, {0.1}, 1.5, true)
    T.eq(xs, nil)
    T.truthy(err:find("outer wall", 1, true))
end)

T.test("dividers: none requested gives an empty list", function()
    T.eq(#D.positions(42, 3, 0, nil, 1.2, true), 0)
end)

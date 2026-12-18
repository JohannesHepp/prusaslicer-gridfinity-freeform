-- Run from the repo root: lua tests/lua/run.lua
package.path = "plugin/de.johanneshepp.gridfinity-freeform/?.lua;tests/lua/?.lua;" .. package.path
local T = require("t")
local suites = {
    "test_tile",
    "test_validate",
    "test_layout_box",
    "test_layout_lid",
    "test_layout_baseplate",
    "test_emit",
    "test_box_command",
    "test_baseplate_command",
    "test_lid_command",
}
for _, name in ipairs(suites) do
    local ok, err = pcall(require, name)
    if not ok then
        T.failed = T.failed + 1
        T.failures[#T.failures + 1] = "loading " .. name .. ": " .. tostring(err)
    end
end
os.exit(T.report() and 0 or 1)

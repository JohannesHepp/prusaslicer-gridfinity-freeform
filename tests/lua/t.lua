-- Tiny assertion and reporting library for the plugin's Lua tests.
local T = {passed = 0, failed = 0, failures = {}}

function T.test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        T.passed = T.passed + 1
    else
        T.failed = T.failed + 1
        T.failures[#T.failures + 1] = name .. ": " .. tostring(err)
    end
end

function T.eq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("%s: expected %s, got %s", msg or "eq", tostring(expected), tostring(actual)), 2)
    end
end

function T.near(actual, expected, tol, msg)
    if type(actual) ~= "number" or math.abs(actual - expected) > (tol or 1e-6) then
        error(string.format("%s: expected %s, got %s", msg or "near", tostring(expected), tostring(actual)), 2)
    end
end

function T.truthy(v, msg)
    if not v then error(msg or "expected a truthy value", 2) end
end

function T.contains(list, needle, msg)
    for _, s in ipairs(list) do
        if string.find(s, needle, 1, true) then return end
    end
    error(string.format("%s: no entry containing %q in {%s}", msg or "contains", needle, table.concat(list, " | ")), 2)
end

function T.report()
    for _, f in ipairs(T.failures) do print("FAIL " .. f) end
    print(string.format("%d passed, %d failed", T.passed, T.failed))
    return T.failed == 0
end

return T

-- Validate dialog settings before anything touches the project (plugin runs are not transactional).
local M = {}

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function add(errors, fmt, ...)
    errors[#errors + 1] = string.format(fmt, ...)
end

local function whole(v, lo, hi, label, errors)
    if type(v) ~= "number" or v ~= math.floor(v) or v < lo or v > hi then
        add(errors, "%s must be a whole number from %d to %d", label, lo, hi)
        return nil
    end
    return math.tointeger(v)
end

local function choice(v, allowed, label, errors)
    for _, a in ipairs(allowed) do
        if v == a then return v end
    end
    add(errors, "%s must be one of: %s", label, table.concat(allowed, ", "))
    return nil
end

function M.box(opts)
    local S = require("gf_spec")
    local e, cfg = {}, {}

    local name = type(opts.name) == "string" and trim(opts.name) or ""
    if name == "" then name = S.DEFAULT_NAME end
    if #name > 80 then add(e, "Name must be at most 80 characters") end
    cfg.name = name

    if type(opts.grid_size) ~= "number" or opts.grid_size < S.GRID_MIN or opts.grid_size > S.GRID_MAX then
        add(e, "Grid size must be from %d to %d mm", S.GRID_MIN, S.GRID_MAX)
    end
    cfg.G = opts.grid_size
    cfg.x = whole(opts.x_units, 1, 10, "X units", e)
    cfg.y = whole(opts.y_units, 1, 10, "Y units", e)
    cfg.z = whole(opts.z_units, 1, 20, "Z units", e)
    cfg.bottom = choice(opts.bottom, {"Solid", "Hollow"}, "Bottom type", e)
    cfg.hollow = cfg.bottom == "Hollow"
    cfg.t = choice(opts.wall, S.THICKNESSES, "Outer wall thickness", e) and tonumber(opts.wall)
    cfg.lip = choice(opts.lip, {"Standard", "None"}, "Lip style", e)
    return cfg, e
end

return M

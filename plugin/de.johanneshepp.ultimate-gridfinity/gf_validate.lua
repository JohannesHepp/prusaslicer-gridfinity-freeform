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
    cfg.x = whole(opts.x_units, 1, 10, "Width", e)
    cfg.y = whole(opts.y_units, 1, 10, "Depth", e)
    local h = opts.height
    local lip_std = opts.lip == true
    if type(opts.lip) ~= "boolean" then add(e, "Stacking lip must be true or false") end
    local min_h = lip_std and (S.SOLID_FLOOR_TOP + S.LIP_H) or S.SOLID_FLOOR_TOP
    if type(h) ~= "number" or h ~= h then
        add(e, "Height must be a number")
    elseif h > S.HEIGHT_MAX then
        add(e, "Height must be at most %d mm", S.HEIGHT_MAX)
    elseif h < min_h - 1e-9 then
        if lip_std then
            add(e, "Height must be at least %.1f mm with a stacking lip", min_h)
        else
            add(e, "Height must be at least %.1f mm", min_h)
        end
    end
    cfg.height = h
    if type(opts.hollow) ~= "boolean" then add(e, "Hollow bottom must be true or false") end
    cfg.hollow = opts.hollow == true
    local w = opts.wall
    if type(w) ~= "number" or w ~= w or w < 0.8 - 1e-6 or w > 2.0 + 1e-6 then
        add(e, "Wall thickness must be from 0.8 to 2.0 mm")
    else
        local r = math.floor(w * 10 + 0.5) / 10
        if math.abs(w - r) > 1e-6 then
            add(e, "Wall thickness must be in 0.1 mm steps (e.g. 1.5)")
        else
            cfg.t = r
            local found = false
            for _, t in ipairs(S.THICKNESSES) do
                if t == S.tstr(r) then found = true end
            end
            assert(found, "no asset for wall thickness " .. r)
        end
    end
    cfg.lip = opts.lip and "Standard" or "None"
    return cfg, e
end

return M

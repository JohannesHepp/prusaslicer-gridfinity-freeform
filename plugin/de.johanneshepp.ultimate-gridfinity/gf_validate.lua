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

local function units_list(str, n, label, errors)
    if str == nil or trim(str) == "" then return nil end
    local out = {}
    for item in string.gmatch(str, "[^,]+") do
        local text = trim(item)
        local v = tonumber(text)
        if v == nil then
            add(errors, "%s: '%s' is not a number", label, text)
        elseif math.abs(v * 4 - math.floor(v * 4 + 0.5)) > 1e-9 then
            add(errors, "%s: %s is not a multiple of 0.25", label, text)
        elseif v <= 0 or v >= n then
            add(errors, "%s: %s must be greater than 0 and less than %d", label, text, n)
        else
            out[#out + 1] = v
        end
    end
    return out
end

function M.box(opts)
    local S = require("gf_spec")
    local dividers = require("gf_dividers")
    local e, cfg = {}, {}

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
    if type(opts.inner_wall) ~= "number" or opts.inner_wall < 0.4 or opts.inner_wall > 3.0 then
        add(e, "Inner wall thickness must be from 0.4 to 3.0 mm")
    end
    cfg.inner = opts.inner_wall
    cfg.lip = choice(opts.lip, {"Standard", "None"}, "Lip style", e)
    cfg.magnets = choice(opts.magnets, {"None", "Standard", "Corner"}, "Magnets", e)
    cfg.screws = choice(opts.screws, {"None", "Standard", "Corner"}, "Screw holes", e)
    if #e > 0 then return cfg, e end

    cfg.magnet_r = (opts.magnet_d or 0) / 2
    cfg.magnet_h = opts.magnet_h or 0
    if cfg.magnets ~= "None" then
        if cfg.magnet_r <= 0 or cfg.magnet_h <= 0 then
            add(e, "Magnet diameter and height must be greater than 0")
        else
            if S.magnet_offset(cfg.G) < cfg.magnet_r + 0.5 then
                add(e, "Grid size %.1f mm is too small for %.1f mm magnets (needs at least %.1f mm)",
                    cfg.G, opts.magnet_d, 2 * (cfg.magnet_r + 0.5 + S.MAGNET_INSET))
            end
            if cfg.hollow then
                if cfg.magnet_r + cfg.t > S.FOOT_H then
                    add(e, "Magnet diameter %.2f mm is too large for a hollow bottom with %.1f mm walls (max %.2f mm)",
                        opts.magnet_d, cfg.t, 2 * (S.FOOT_H - cfg.t))
                end
                if cfg.magnet_h + cfg.t > S.FOOT_H then
                    add(e, "Magnet height %.2f mm is too tall for a hollow bottom with %.1f mm walls (max %.2f mm)",
                        cfg.magnet_h, cfg.t, S.FOOT_H - cfg.t)
                end
            elseif cfg.magnet_h > S.SOLID_MAGNET_MAX_H then
                add(e, "Magnet height %.2f mm is too tall (max %.2f mm)", cfg.magnet_h, S.SOLID_MAGNET_MAX_H)
            end
        end
    end
    cfg.screw_depth = cfg.hollow and (S.FOOT_H - cfg.t) or S.SCREW_DEPTH

    local count_x = whole(opts.dividers_x, 0, 20, "Dividers across X", e)
    local count_y = whole(opts.dividers_y, 0, 20, "Dividers across Y", e)
    local px = units_list(opts.positions_x, cfg.x, "Divider positions X", e)
    local py = units_list(opts.positions_y, cfg.y, "Divider positions Y", e)
    if #e > 0 then return cfg, e end

    local wants = count_x > 0 or count_y > 0 or (px and #px > 0) or (py and #py > 0)
    if wants and not cfg.hollow and cfg.z < 2 then
        add(e, "Dividers need at least 2 Z units with a solid bottom")
        return cfg, e
    end
    local err
    cfg.div_x, err = dividers.positions(cfg.G, cfg.x, count_x, px, cfg.t, cfg.hollow)
    if not cfg.div_x then add(e, "%s", err) end
    cfg.div_y, err = dividers.positions(cfg.G, cfg.y, count_y, py, cfg.t, cfg.hollow)
    if not cfg.div_y then add(e, "%s", err) end
    return cfg, e
end

return M

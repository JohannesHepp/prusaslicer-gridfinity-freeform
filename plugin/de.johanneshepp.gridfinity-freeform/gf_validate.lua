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

-- A number from lo to hi (mm), or nil (plus an error).
local function ranged(v, lo, hi, label, errors)
    if type(v) ~= "number" or v ~= v or v < lo - 1e-9 or v > hi + 1e-9 then
        add(errors, "%s must be from %g to %g mm", label, lo, hi)
        return nil
    end
    return v
end

local function checked_name(v, default, errors)
    local name = type(v) == "string" and trim(v) or ""
    if name == "" then name = default end
    if #name > 80 then add(errors, "Name must be at most 80 characters") end
    return name
end

-- Returns nil (plus an error) for an unusable grid size.
local function checked_grid(v, S, errors)
    if type(v) == "number" and v >= S.GRID_MIN and v <= S.GRID_MAX then return v end
    add(errors, "Grid size must be from %d to %d mm", S.GRID_MIN, S.GRID_MAX)
    return nil
end

-- Returns the wall thickness rounded to its 0.1 mm step, or nil (plus an error).
local function checked_wall(w, S, errors)
    if type(w) ~= "number" or w ~= w or w < 0.8 - 1e-6 or w > 2.0 + 1e-6 then
        add(errors, "Wall thickness must be from 0.8 to 2.0 mm")
        return nil
    end
    local r = math.floor(w * 10 + 0.5) / 10
    if math.abs(w - r) > 1e-6 then
        add(errors, "Wall thickness must be in 0.1 mm steps (e.g. 1.5)")
        return nil
    end
    local found = false
    for _, t in ipairs(S.THICKNESSES) do
        if t == S.tstr(r) then found = true end
    end
    assert(found, "no asset for wall thickness " .. r)
    return r
end

-- The id of the dropdown entry whose label is v; a missing value means entry 1.
local function choice(v, entries, label, errors)
    if v == nil then return entries[1].id end
    for _, c in ipairs(entries) do
        if v == c.label then return c.id end
    end
    add(errors, "Unknown %s choice", label)
    return nil
end

function M.box(opts)
    local S = require("gf_spec")
    local e, cfg = {}, {}

    cfg.name = checked_name(opts.name, S.DEFAULT_NAME, e)
    cfg.G = checked_grid(opts.grid_size, S, e)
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
    cfg.t = checked_wall(opts.wall, S, e)
    cfg.lip = opts.lip and "Standard" or "None"
    return cfg, e
end

-- One direction of a baseplate: n full cells with `lo` mm before (left/front) and `hi` mm after them.
local function axis(G, n, lo, hi)
    return {n = n, lo = lo, hi = hi, size = G * n + lo + hi}
end

local function custom_axis(S, G, total, align, label, errors)
    if type(total) ~= "number" or not (total > 0) then
        add(errors, "%s must be filled in for a custom size", label)
        return nil
    end
    if not G then return nil end
    if total < G - 1e-9 then
        add(errors, "%s must be at least one grid size (%g mm)", label, G)
        return nil
    end
    if total >= G * (S.MAX_CELLS + 1) - 1e-9 then
        add(errors, "%s must be at most %d full cells", label, S.MAX_CELLS)
        return nil
    end
    if not align then return nil end
    local n = math.floor(total / G + 1e-9)
    local rest = total - n * G
    if rest < S.MIN_REST - 1e-6 then rest = 0 end
    local lo = rest * (align + 1) / 2
    return axis(G, n, lo, rest - lo)
end

function M.baseplate(opts)
    local S = require("gf_spec")
    local e, cfg = {}, {}
    cfg.name = checked_name(opts.name, S.DEFAULT_PLATE_NAME, e)
    cfg.G = checked_grid(opts.grid_size, S, e)

    if opts.size_mode == nil then cfg.mode = S.SIZE_MODES[1].id end
    for _, m in ipairs(S.SIZE_MODES) do
        if opts.size_mode == m.label then cfg.mode = m.id end
    end
    -- Only the fields the size choice uses are checked: the dialog can't hide the others.
    if cfg.mode == nil then
        add(e, "Unknown custom size choice")
    elseif cfg.mode == "none" then
        local x = whole(opts.x_units, 1, S.MAX_CELLS, "Width", e)
        local y = whole(opts.y_units, 1, S.MAX_CELLS, "Depth", e)
        cfg.x = cfg.G and x and axis(cfg.G, x, 0, 0)
        cfg.y = cfg.G and y and axis(cfg.G, y, 0, 0)
    else
        local ax = whole(opts.align_x, -1, 1, "Align X", e)
        local ay = whole(opts.align_y, -1, 1, "Align Y", e)
        cfg.x = custom_axis(S, cfg.G, opts.total_x, ax, "Total width", e)
        cfg.y = custom_axis(S, cfg.G, opts.total_y, ay, "Total depth", e)
    end
    return cfg, e
end

function M.lid(opts)
    local S = require("gf_spec")
    local e, cfg = {}, {}
    cfg.name = checked_name(opts.name, S.DEFAULT_LID_NAME, e)
    cfg.G = checked_grid(opts.grid_size, S, e)
    cfg.x = whole(opts.x_units, 1, S.MAX_CELLS, "Width", e)
    cfg.y = whole(opts.y_units, 1, S.MAX_CELLS, "Depth", e)
    cfg.hollow = choice(opts.bottom, S.LID_BOTTOMS, "bottom", e) == "hollow"
    cfg.grid = choice(opts.grid, S.LID_GRIDS, "grid", e) ~= "whole"
    -- Only a hollow lid uses the wall: the dialog can't hide the field for a filled one.
    if cfg.hollow then cfg.t = checked_wall(opts.wall, S, e) end

    -- Text: empty means none, and then its other fields are not checked.
    local text = type(opts.text) == "string" and trim(opts.text) or ""
    if text ~= "" then
        cfg.text = text
        cfg.font = choice(opts.font, S.LID_FONTS, "font", e)
        cfg.bold = choice(opts.weight, S.LID_WEIGHTS, "weight", e) == "bold"
        cfg.letter_h = ranged(opts.letter_h, S.LETTER_H_MIN, S.LETTER_H_MAX, "Letter height", e)
        cfg.text_h = ranged(opts.text_h, S.TEXT_H_MIN, S.TEXT_H_MAX, "Text height", e)
        if cfg.hollow and cfg.grid then add(e, "Text needs a filled lid or a hollow lid without grid") end
    end
    return cfg, e
end

return M

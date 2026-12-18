-- Gridfinity constants and grid helpers (mm). No requires, no api: safe to load anywhere.
-- G is the grid size (one value for X and Y).
local S = {}

S.CLEAR = 0.25            -- per side; cell outline = G - 0.5
S.R = 3.75                -- outer corner radius
S.FOOT_H = 4.75
S.SOLID_FLOOR_TOP = 7.0
S.HEIGHT_MAX = 300 -- largest total bin height in mm
S.STANDARD_GRID = 42.0
S.GRID_MIN = 20
S.GRID_MAX = 100
S.DEFAULT_NAME = "Gridfinity bin"
S.RUNS = {42.0, 32.0, 16.0, 8.0, 4.0, 2.0}
S.TUBE_HEIGHTS = {7.0, 2.25}
S.LIP_H = 4.4 -- stacking lip height above the wall top
S.CORNER_MAX_INSET = 3.7  -- corner pieces stop here; centre cubes reach to it
S.TRIM_Z = 4.7            -- hollow: frame trims start just below the frame
S.STRIP_HALF = 0.5        -- hollow: half width of the ridge strips between cells
S.ROT_SIGN = 1            -- sign PrusaSlicer uses for rotate.z; confirmed in Task 11
S.THICKNESSES = {"0.8", "0.9", "1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "1.8", "1.9", "2.0"}

-- Baseplate
S.DEFAULT_PLATE_NAME = "Gridfinity baseplate"
S.PLATE_R = 4.0           -- outer corner radius
S.PLATE_H = 4.65
S.PLATE_RIDGE_HALF = 2.85 -- half width of a ridge at the bottom
S.PLATE_SEAM = 0.1        -- how far thin padding reaches into its half ridge, staying under the slope
S.MAX_CELLS = 10          -- per direction
S.MIN_REST = 0.1          -- a smaller rest of a custom size is dropped
-- Entries of the size dropdown; baseplate.lua repeats the labels (no require at scan time).
S.SIZE_MODES = {
    {id = "none", label = "No custom size: fields below are ignored"},
    {id = "padding", label = "Custom size, padding: solid edge fills the rest"},
    {id = "cut", label = "Custom size, cut: partial cells fill the rest"},
}

-- Lid
S.DEFAULT_LID_NAME = "Gridfinity lid"
-- Entries of the lid's dropdowns; lid.lua repeats the labels (no require at scan time).
S.LID_BOTTOMS = {
    {id = "filled", label = "Filled bottom"},
    {id = "hollow", label = "Hollow bottom (saves material)"},
}
S.LID_GRIDS = {
    {id = "grid", label = "With grid: one foot per cell"},
    {id = "whole", label = "Without grid: one foot for the whole lid"},
}
-- Lid text. Fonts are family names api.get_font finds on macOS and Windows; lid.lua repeats the labels.
S.LID_FONTS = {}
for _, f in ipairs({"Arial", "Arial Black", "Times New Roman", "Courier New", "Georgia", "Verdana",
                    "Trebuchet MS", "Impact", "Comic Sans MS", "Tahoma"}) do
    S.LID_FONTS[#S.LID_FONTS + 1] = {id = f, label = "Font: " .. f}
end
S.LID_WEIGHTS = {
    {id = "regular", label = "Regular text"},
    {id = "bold", label = "Bold text (thickened)"},
}
S.LETTER_H_MIN, S.LETTER_H_MAX = 3, 40   -- capital letter height
S.TEXT_H_MIN, S.TEXT_H_MAX = 0.2, 5      -- how far the text stands up
S.TEXT_MARGIN = 3                        -- filled lid: text stays this far inside the outline
S.BOLD_R = 0.015                         -- bold copies sit this fraction of the letter height around it
S.TEXT_REF_LINE_H = 10                   -- line_height at which the font's "H" is measured

function S.tstr(t) return string.format("%.1f", t) end
function S.is_standard(G) return math.abs(G - S.STANDARD_GRID) < 1e-9 end
function S.cell_half(G) return G / 2 - S.CLEAR end
function S.cell_center(G, i) return S.cell_half(G) + G * i end
function S.outline(G, n) return G * n - 2 * S.CLEAR end
function S.grid_line(G, k) return G * k - S.CLEAR end

return S

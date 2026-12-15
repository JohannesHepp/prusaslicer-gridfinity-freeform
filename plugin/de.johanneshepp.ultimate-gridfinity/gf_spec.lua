-- Gridfinity constants and grid helpers (mm). No requires, no api: safe to load anywhere.
-- G is the grid size (one value for X and Y).
local S = {}

S.CLEAR = 0.25            -- per side; cell outline = G - 0.5
S.R = 3.75                -- outer corner radius
S.FOOT_H = 4.75
S.SOLID_FLOOR_TOP = 7.0
S.UNIT_Z = 7.0
S.STANDARD_GRID = 42.0
S.GRID_MIN = 20
S.GRID_MAX = 100
S.MAGNET_INSET = 8.0      -- magnet/screw centres sit G/2 - 8 from the cell centre (13 at 42)
S.SCREW_R = 1.5
S.SCREW_DEPTH = 6.0
S.SOLID_MAGNET_MAX_H = 3.95
S.RUNS = {42.0, 32.0, 16.0, 8.0, 4.0, 2.0}
S.TUBE_HEIGHTS = {7.0, 2.25}
S.CORNER_MAX_INSET = 3.7  -- corner pieces stop here; centre cubes reach to it
S.FILL_HALF = 0.2         -- pocket-fill sides are 0.4 mm thick
S.FILL_REACH = 0.3        -- fill sides reach this far past the pocket's deepest inset
S.FILL_GROW = 0.05
S.SNAP = 5.0              -- hollow: dividers this close to a cell boundary snap onto the ridge
S.TRIM_Z = 4.7            -- hollow: frame trims start just below the frame
S.STRIP_HALF = 0.5        -- hollow: half width of the ridge strips between cells
S.ROT_SIGN = 1            -- sign PrusaSlicer uses for rotate.z; confirmed in Task 11
S.THICKNESSES = {"0.8", "0.9", "1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "1.8", "1.9", "2.0"}

function S.tstr(t) return string.format("%.1f", t) end
function S.is_standard(G) return math.abs(G - S.STANDARD_GRID) < 1e-9 end
function S.cell_half(G) return G / 2 - S.CLEAR end
function S.cell_center(G, i) return S.cell_half(G) + G * i end
function S.outline(G, n) return G * n - 2 * S.CLEAR end
function S.grid_line(G, k) return G * k - S.CLEAR end
function S.magnet_offset(G) return G / 2 - S.MAGNET_INSET end

-- Deepest inset of the hollow pocket (its floor edge), matching assets-gen/pieces.pocket_profile.
function S.pocket_bottom_inset(t)
    local K = math.sqrt(2) - 1
    if t < 0.8 + t * K then return 2.95 + t * K end
    return 2.15 + t
end

return S

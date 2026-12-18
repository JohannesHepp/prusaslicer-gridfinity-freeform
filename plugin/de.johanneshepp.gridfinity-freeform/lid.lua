-- Gridfinity Freeform -> Lid. Top level holds declarations only: PrusaSlicer evaluates this file during its
-- plugin scan without `api` or `require`. A lid is a box's bottom without walls or lip; it seats in the
-- stacking lip of a box with the same grid size and units.
info = {
    id = "de.johanneshepp.gridfinity-freeform.lid",
    type = "project.plugin",
    title = "Gridfinity Lid",
    menu = "Gridfinity Freeform/Lid",
    -- The labels are box.lua's, padded so the inputs line up as explained there.
    -- Dropdowns are drawn without their label, so every entry explains itself. Their texts repeat
    -- LID_BOTTOMS and LID_GRIDS in gf_spec.lua (no require at scan time). Plugin dialogs can't show or
    -- hide fields depending on another one (3.0.0-alpha15).
    params = {
        {name = "name", label = "Name\u{2003}\u{2003}\u{2003}\u{2003}\u{2003}\u{2002}\u{2009}\u{2009}\u{2009}\u{2009}\u{200A}",
            type = "string", default = "Gridfinity lid"},
        {name = "grid_size", label = "Grid size (mm)\u{2003}\u{2003}\u{2009}\u{200A}", type = "float", default = 42.0},
        {name = "x_units", label = "Width (grid units)\u{2003}", type = "int", default = 2},
        {name = "y_units", label = "Depth (grid units)\u{2002}\u{2009}\u{2009}\u{200A}", type = "int", default = 2},
        {name = "bottom", label = "Bottom", type = "combobox", default = "Filled bottom",
            allowed_values = {"Filled bottom", "Hollow bottom (saves material)"}},
        {name = "wall", label = "Wall 0.8–2.0 (mm)\u{2009}\u{2009}\u{2009}", type = "float", default = 1.5},
        {name = "grid", label = "Grid", type = "combobox", default = "With grid: one foot per cell",
            allowed_values = {"With grid: one foot per cell", "Without grid: one foot for the whole lid"}},
    },
}

function execute(opts)
    local spec = require("gf_spec")
    local cfg, errors = require("gf_validate").lid(opts)
    if #errors > 0 then
        error("Gridfinity Lid: " .. table.concat(errors, "; "), 0)
    end
    local parts = require("gf_layout_lid").build(cfg)
    require("gf_emit").emit(api, VolumeType, parts, spec.ROT_SIGN, cfg.name)
end

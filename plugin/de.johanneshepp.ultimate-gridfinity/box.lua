-- Ultimate Gridfinity -> Box. Top level holds declarations only: PrusaSlicer evaluates this file during
-- its plugin scan without `api` or `require`.
info = {
    id = "de.johanneshepp.ultimate-gridfinity.box",
    type = "project.plugin",
    title = "Gridfinity Box",
    menu = "Ultimate Gridfinity/Box",
    -- PrusaSlicer gives each input the row width its label leaves over, and has no layout options. The
    -- trailing spaces (em 2003, en 2002, thin 2009, hair 200A) make all labels equally wide in its UI
    -- font so the inputs line up. Changing a label means re-padding it (see test_box_command.lua).
    -- Toggles draw their label on the right, so they go last. Dropdowns are drawn without any label, so
    -- don't use them. PrusaSlicer reuses the last run's values by name: a param that changes type needs a
    -- new name.
    params = {
        {name = "name", label = "Name\u{2003}\u{2003}\u{2003}\u{2003}\u{2003}\u{2002}\u{2009}\u{2009}\u{2009}\u{2009}\u{200A}",
            type = "string", default = "Gridfinity bin"},
        {name = "grid_size", label = "Grid size (mm)\u{2003}\u{2003}\u{2009}\u{200A}", type = "float", default = 42.0},
        {name = "x_units", label = "Width (grid units)\u{2003}", type = "int", default = 2},
        {name = "y_units", label = "Depth (grid units)\u{2002}\u{2009}\u{2009}\u{200A}", type = "int", default = 2},
        {name = "height", label = "Total height (mm)\u{2002}\u{200A}\u{200A}\u{200A}\u{200A}", type = "float", default = 25.4},
        {name = "wall", label = "Wall 0.8–2.0 (mm)\u{2009}\u{2009}\u{2009}", type = "float", default = 1.5},
        {name = "hollow", label = "Hollow bottom (saves material)", type = "bool", default = false},
        {name = "lip", label = "Stacking lip", type = "bool", default = true},
    },
}

function execute(opts)
    local spec = require("gf_spec")
    local cfg, errors = require("gf_validate").box(opts)
    if #errors > 0 then
        error("Gridfinity Box: " .. table.concat(errors, "; "), 0)
    end
    local parts = require("gf_layout_box").build(cfg)
    require("gf_emit").emit(api, VolumeType, parts, spec.ROT_SIGN, cfg.name)
end

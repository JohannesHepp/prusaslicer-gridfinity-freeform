-- Ultimate Gridfinity -> Box. Top level holds declarations only: PrusaSlicer evaluates this file during
-- its plugin scan without `api` or `require`.
info = {
    id = "de.johanneshepp.ultimate-gridfinity.box",
    type = "project.plugin",
    title = "Gridfinity Box",
    menu = "Ultimate Gridfinity/Box",
    params = {
        {name = "name", label = "Name", type = "string", default = "Gridfinity bin"},
        {name = "grid_size", label = "Grid size (mm, X and Y; standard 42)", type = "float", default = 42.0},
        {name = "x_units", label = "Width (grid units)", type = "int", default = 2},
        {name = "y_units", label = "Depth (grid units)", type = "int", default = 2},
        {name = "height", label = "Height (mm, total)", type = "float", default = 25.4},
        {name = "bottom", label = "Bottom type", type = "combobox", default = "Solid",
         allowed_values = {"Solid", "Hollow"}},
        {name = "wall", label = "Outer wall / hollow shell thickness (mm)", type = "combobox", default = "1.5",
         allowed_values = {"0.8", "0.9", "1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "1.8", "1.9",
                           "2.0"}},
        {name = "lip", label = "Lip style", type = "combobox", default = "Standard",
         allowed_values = {"Standard", "None"}},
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

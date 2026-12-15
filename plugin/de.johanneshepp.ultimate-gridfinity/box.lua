-- Ultimate Gridfinity -> Box. Top level holds declarations only: PrusaSlicer evaluates this file during
-- its plugin scan without `api` or `require`.
info = {
    id = "de.johanneshepp.ultimate-gridfinity.box",
    type = "project.plugin",
    title = "Gridfinity Box",
    menu = "Ultimate Gridfinity/Box",
    params = {
        {name = "grid_size", label = "Grid size (mm, X and Y; standard 42)", type = "float", default = 42.0},
        {name = "x_units", label = "X units", type = "int", default = 2},
        {name = "y_units", label = "Y units", type = "int", default = 2},
        {name = "z_units", label = "Z units (7 mm)", type = "int", default = 3},
        {name = "bottom", label = "Bottom type", type = "combobox", default = "Solid",
         allowed_values = {"Solid", "Hollow"}},
        {name = "wall", label = "Outer wall / hollow shell thickness (mm)", type = "combobox", default = "1.5",
         allowed_values = {"0.8", "0.9", "1.0", "1.1", "1.2", "1.3", "1.4", "1.5", "1.6", "1.7", "1.8", "1.9",
                           "2.0"}},
        {name = "inner_wall", label = "Divider thickness (mm)", type = "float", default = 0.8},
        {name = "lip", label = "Lip style", type = "combobox", default = "Standard",
         allowed_values = {"Standard", "None"}},
        {name = "magnets", label = "Magnets", type = "combobox", default = "None",
         allowed_values = {"None", "Standard", "Corner"}},
        {name = "magnet_d", label = "Magnet diameter (mm)", type = "float", default = 6.2},
        {name = "magnet_h", label = "Magnet height (mm)", type = "float", default = 2.1},
        {name = "screws", label = "Screw holes", type = "combobox", default = "None",
         allowed_values = {"None", "Standard", "Corner"}},
        {name = "dividers_x", label = "Dividers across X (count)", type = "int", default = 0},
        {name = "dividers_y", label = "Dividers across Y (count)", type = "int", default = 0},
        {name = "positions_x", label = "Divider positions X (units, e.g. 0.5, 1.25)", type = "string", default = ""},
        {name = "positions_y", label = "Divider positions Y (units, e.g. 0.5, 1.25)", type = "string", default = ""},
    },
}

function execute(opts)
    local spec = require("gf_spec")
    local cfg, errors = require("gf_validate").box(opts)
    if #errors > 0 then
        error("Gridfinity Box: " .. table.concat(errors, "; "), 0)
    end
    local parts = require("gf_layout_box").build(cfg)
    require("gf_emit").emit(api, VolumeType, parts, spec.ROT_SIGN)
end

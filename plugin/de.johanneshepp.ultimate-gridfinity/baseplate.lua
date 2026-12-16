-- Ultimate Gridfinity -> Baseplate. Top level holds declarations only: PrusaSlicer evaluates this file
-- during its plugin scan without `api` or `require`.
info = {
    id = "de.johanneshepp.ultimate-gridfinity.baseplate",
    type = "project.plugin",
    title = "Gridfinity Baseplate",
    menu = "Ultimate Gridfinity/Baseplate",
    -- The trailing spaces make all labels equally wide so the inputs line up, as explained in box.lua.
    params = {
        {name = "name", label = "Name\u{2003}\u{2003}\u{2003}\u{2003}\u{2003}\u{2003}\u{2009}\u{2009}",
            type = "string", default = "Gridfinity baseplate"},
        {name = "grid_size", label = "Grid size (mm)\u{2003}\u{2009}\u{2009}\u{2009}\u{2009}\u{2009}\u{200A}\u{200A}\u{200A}\u{200A}\u{200A}",
            type = "float", default = 42.0},
        {name = "x_units", label = "Width (grid units)\u{2003}\u{200A}", type = "int", default = 2},
        {name = "y_units", label = "Depth (grid units)\u{2003}", type = "int", default = 2},
        -- Drawn without its label, so every entry explains itself. Plugin dialogs can't show or hide fields
        -- depending on another one (3.0.0-alpha15). Once they can, show only the fields that count.
        {name = "size_mode", label = "Custom size", type = "combobox",
            default = "No custom size: fields below are ignored",
            allowed_values = {   -- same texts as SIZE_MODES in gf_spec.lua
                "No custom size: fields below are ignored",
                "Custom size, padding: solid edge fills the rest",
                "Custom size, cut: partial cells fill the rest",
            }},
        {name = "total_x", label = "Total width (mm)\u{2009}\u{2009}\u{2009}\u{2009}\u{2009}\u{200A}\u{200A}\u{200A}\u{200A}",
            type = "float", default = 0.0},
        {name = "total_y", label = "Total depth (mm)\u{2003}\u{200A}", type = "float", default = 0.0},
        {name = "align_x", label = "Align X (-1, 0, 1)\u{2003}\u{2002}\u{2009}\u{2009}", type = "int", default = 0},
        {name = "align_y", label = "Align Y (-1, 0, 1)\u{2003}\u{2002}\u{2009}\u{2009}", type = "int", default = 0},
    },
}

function execute(opts)
    local spec = require("gf_spec")
    local cfg, errors = require("gf_validate").baseplate(opts)
    if #errors > 0 then
        error("Gridfinity Baseplate: " .. table.concat(errors, "; "), 0)
    end
    local parts = require("gf_layout_baseplate").build(cfg)
    require("gf_emit").emit(api, VolumeType, parts, spec.ROT_SIGN, cfg.name)
end

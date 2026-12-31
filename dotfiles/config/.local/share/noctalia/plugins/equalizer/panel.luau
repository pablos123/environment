--!nonstrict
-- Equalizer panel: one vertical slider per band, presets and an on/off switch.
local eq = require("./eq.luau")

local BAND_WIDTH = 47
local SLIDER_LENGTH = 180 -- the length ui.slider takes in a row, whatever its width says
local PRESET_WIDTH = 170
local PRESETS = {
    { name = "Flat", gains = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 } },
    { name = "Bass boost", gains = { 6, 5, 4, 2, 0, 0, 0, 0, 0, 0 } },
    { name = "Treble boost", gains = { 0, 0, 0, 0, 0, 0, 2, 4, 5, 6 } },
    { name = "Voice", gains = { -4, -3, -1, 1, 3, 4, 4, 3, 1, 0 } },
}

local settings = eq.load()
local available = true
local applying = false
local pending = false
local render

-- Dragging changes values faster than pw-cli runs: keep one call in flight and
-- follow it with the latest values.
local function push()
    if applying then
        pending = true
        return
    end
    applying = true
    eq.apply(settings, function(ok)
        applying = false
        if pending then
            pending = false
            push()
            return
        end
        eq.save(settings)
        if ok ~= available then
            available = ok
            render()
        end
    end)
end

local function change()
    render()
    push()
end

local function presetIndex()
    for i, preset in ipairs(PRESETS) do
        local same = true
        for band, gain in ipairs(preset.gains) do
            if settings.gains[band] ~= gain then
                same = false
                break
            end
        end
        if same then
            return i
        end
    end
    return nil
end

local function presetSelect()
    local options = {}
    for _, preset in ipairs(PRESETS) do
        table.insert(options, preset.name)
    end
    local current = presetIndex()
    if current == nil then
        table.insert(options, "Custom")
        current = #options
    end
    -- ui.select only respects a width given by its parent.
    return ui.column({ width = PRESET_WIDTH, align = "stretch" }, {
        ui.select({
            key = "preset",
            options = options,
            selectedIndex = current - 1,
            enabled = settings.enabled,
            onChange = function(index)
                local preset = PRESETS[(tonumber(index) or -1) + 1]
                if preset ~= nil then
                    settings.gains = table.clone(preset.gains)
                    change()
                end
            end,
        }),
    })
end

local function band(i, name)
    local gain = settings.gains[i]
    return ui.column({ key = "band-" .. i, width = BAND_WIDTH, align = "center", gap = 4 }, {
        ui.label({
            text = if gain == 0 then "0" else string.format("%+g", gain),
            fontSize = 12,
            color = if settings.enabled and gain ~= 0 then "primary" else "on_surface_variant",
        }),
        -- ui.slider is horizontal only: center it on this narrow row and turn it.
        ui.row({ width = BAND_WIDTH, height = SLIDER_LENGTH, align = "center" }, {
            ui.slider({
                key = "slider-" .. i,
                translateX = (BAND_WIDTH - SLIDER_LENGTH) / 2,
                rotation = -90,
                min = -eq.MAX_DB,
                max = eq.MAX_DB,
                step = 1,
                value = gain,
                enabled = settings.enabled,
                onChange = function(value)
                    local new = tonumber(value)
                    if new ~= nil and new ~= settings.gains[i] then
                        settings.gains[i] = new
                        change()
                    end
                end,
            }),
        }),
        ui.label({ text = name, fontSize = 12, color = "on_surface_variant" }),
    })
end

render = function()
    local header = ui.row({ align = "center", gap = 12 }, {
        ui.label({ text = "Equalizer", fontSize = 16, fontWeight = "bold", color = "primary", flexGrow = 1 }),
        presetSelect(),
        ui.toggle({
            key = "enabled",
            checked = settings.enabled,
            onChange = function(value)
                settings.enabled = value == "true"
                change()
            end,
        }),
    })

    local body
    if available then
        local bands = {}
        for i, name in ipairs(eq.BANDS) do
            table.insert(bands, band(i, name))
        end
        body = ui.row({ justify = "center" }, bands)
    else
        body = ui.row({ align = "center", gap = 12 }, {
            ui.label({ text = "The equalizer is not loaded.", color = "error", flexGrow = 1 }),
            ui.button({
                text = "Load it",
                onClick = function()
                    noctalia.runAsync({ "systemctl", "--user", "restart", "filter-chain.service" }, function()
                        noctalia.runAsync({ "sleep", "1" }, push)
                    end)
                end,
            }),
        })
    end

    panel.render(ui.column({ gap = 12, align = "stretch" }, {
        header,
        ui.column({
            padding = 12,
            fill = "surface_container",
            border = "outline_variant",
            borderWidth = 1,
            radius = 12,
            align = "stretch",
        }, { body }),
    }))
end

function onOpen(_context)
    settings = eq.load()
    render()
    push()
end

--!nonstrict
-- Audio profiles panel: mirrors the built-in Control Center Audio tab's cards
-- and row layout. Colors are palette roles so they follow the current wallpaper.
local audio = require("./audio.luau")

local TITLE_MAX_WIDTH = 460
local ROW_LABEL_MAX_WIDTH = 190
local SELECT_WIDTH = 240
local state = noctalia.state.get("snapshot")
local render

local function refresh()
    audio.fetch(function(fresh)
        state = fresh
        noctalia.state.set("snapshot", fresh)
        render()
    end)
end

local function card(children)
    return ui.column({
        gap = 8,
        padding = 12,
        fill = "surface_container",
        border = "outline_variant",
        borderWidth = 1,
        radius = 12,
    }, children)
end

local function cardTitle(text)
    return ui.row({ tooltip = text, align = "start" }, {
        ui.label({
            text = text,
            fontSize = 14,
            fontWeight = "bold",
            color = "on_surface",
            maxLines = 1,
            maxWidth = TITLE_MAX_WIDTH,
        }),
    })
end

local function row(label, options, selected, onChange)
    return ui.row({ align = "center", gap = 12 }, {
        ui.row({ tooltip = label, flexGrow = 1, align = "start" }, {
            ui.label({
                text = label,
                fontWeight = "medium",
                color = "on_surface_variant",
                maxLines = 1,
                maxWidth = ROW_LABEL_MAX_WIDTH,
            }),
        }),
        (function()
            if #options == 0 then
                return ui.label({ text = "None", color = "on_surface_variant" })
            end
            local selectedIndex = nil
            for i, option in ipairs(options) do
                if option == selected then
                    selectedIndex = i - 1
                    break
                end
            end
            -- ui.select ignores its own width and grows to fit its text; it only
            -- shrinks and elides when stretched by a fixed-width parent.
            return ui.column({ width = SELECT_WIDTH, align = "stretch" }, {
                ui.select({
                    options = options,
                    selectedIndex = selectedIndex or 0,
                    onChange = function(index, _text)
                        local i = tonumber(index)
                        if i ~= nil then
                            onChange(i + 1)
                        end
                    end,
                }),
            })
        end)(),
    })
end

render = function()
    local header = {
        ui.label({
            text = "Audio",
            fontSize = 16,
            fontWeight = "bold",
            color = "primary",
            flexGrow = 1,
        }),
    }
    if noctalia.getSetting("shell.show_close_buttons") ~= false then
        table.insert(header, ui.button({
            glyph = "close",
            variant = "ghost",
            onClick = function()
                panel.close()
            end,
        }))
    end

    local children = { ui.row({ align = "center", gap = 8 }, header) }

    if state == nil then
        table.insert(children, card({
            ui.label({ text = "Could not read audio devices.", color = "error" }),
        }))
        panel.render(ui.column({ gap = 12, align = "stretch" }, children))
        return
    end

    local cardRows = { cardTitle("Devices") }
    if #state.cards == 0 then
        table.insert(cardRows, ui.label({
            text = "No sound cards available.",
            color = "on_surface_variant",
        }))
    end
    for _, cardState in ipairs(state.cards) do
        local options = {}
        local activeLabel = nil
        for _, profile in ipairs(cardState.profiles) do
            local label = profile.label
            if not profile.available then
                label = label .. " (unavailable)"
            end
            table.insert(options, label)
            if profile.name == cardState.activeProfile then
                activeLabel = label
            end
        end
        table.insert(cardRows, row(cardState.label, options, activeLabel, function(i)
            local profile = cardState.profiles[i]
            if profile ~= nil and profile.name ~= cardState.activeProfile then
                audio.setProfile(cardState.name, profile.name, function(ok)
                    if ok then
                        refresh()
                    end
                end)
            end
        end))
    end
    table.insert(children, card(cardRows))

    if #state.streams > 0 and #state.sinks > 0 then
        local sinkOptions = {}
        for _, sink in ipairs(state.sinks) do
            table.insert(sinkOptions, sink.label)
        end
        local appRows = { cardTitle("Applications") }
        for _, stream in ipairs(state.streams) do
            local currentSink = nil
            for _, sink in ipairs(state.sinks) do
                if sink.index == stream.sinkIndex then
                    currentSink = sink.label
                    break
                end
            end
            table.insert(appRows, row(stream.label, sinkOptions, currentSink, function(i)
                local sink = state.sinks[i]
                if sink ~= nil and sink.index ~= stream.sinkIndex then
                    audio.moveStream(stream.index, sink.name, function(ok)
                        if ok then
                            refresh()
                        end
                    end)
                end
            end))
        end
        table.insert(children, card(appRows))
    end

    local root
    if #state.cards + #state.streams > 8 then
        root = ui.scroll({ gap = 12 }, children)
    else
        root = ui.column({ gap = 12, align = "stretch" }, children)
    end
    panel.render(root)
end

function onOpen(_context)
    audio.fetch(function(fresh)
        state = fresh
        noctalia.state.set("snapshot", fresh)
        render()
    end)
end

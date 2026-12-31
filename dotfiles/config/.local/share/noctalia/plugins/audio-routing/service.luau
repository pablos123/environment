--!nonstrict
-- Keeps the shared snapshot up to date for the panel.
local audio = require("./audio.luau")

noctalia.setUpdateInterval(2500)

local function publish(state)
    if state ~= nil then
        noctalia.state.set("snapshot", state)
    end
end

function update()
    audio.fetch(publish)
end

function onIpc(event)
    if event == "refresh" or event == "status" then
        audio.fetch(function(state)
            publish(state)
            if event == "status" and state ~= nil then
                for _, card in ipairs(state.cards) do
                    noctalia.log("audio-profiles: " .. card.label .. " = " .. tostring(card.activeProfile))
                end
                for _, stream in ipairs(state.streams) do
                    noctalia.log("audio-profiles: " .. stream.label .. " -> sink " .. stream.sinkIndex)
                end
            end
        end)
    end
end

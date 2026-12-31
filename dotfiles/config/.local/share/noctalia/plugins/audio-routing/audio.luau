--!nonstrict
-- Shared helpers for reading sound cards, sinks and application streams via pactl.

local SNAPSHOT_CMD = table.concat({
    "pactl -f json list cards",
    "printf '\\n__SINKS__\\n'",
    "pactl -f json list sinks",
    "printf '\\n__STREAMS__\\n'",
    "pactl -f json list sink-inputs",
}, "; ")

-- The equalizer sits between the apps and the real output (see the equalizer
-- plugin), so its two ends are neither a device nor an app to list.
local EQUALIZER_INPUT = "effect_input.equalizer"
local EQUALIZER_OUTPUT = "effect_output.equalizer"

local PROFILE_LABELS = {
    off = "Off",
    ["a2dp-sink"] = "A2DP (music)",
    ["a2dp-sink-sbc_xq"] = "A2DP XQ",
    ["headset-head-unit"] = "Headset (calls)",
    ["headset-head-unit-cvsd"] = "Headset (CVSD)",
    ["pro-audio"] = "Pro Audio",
}

local function decoded(text)
    if text == nil then
        return nil
    end
    local ok, value = pcall(function()
        return noctalia.json.decode(text)
    end)
    if ok then
        return value
    end
    return nil
end

local function part(text, startMark, endMark)
    local from = 1
    if startMark ~= nil then
        local startPos = text:find(startMark, 1, true)
        if startPos == nil then
            return nil
        end
        from = startPos + #startMark
    end
    local to = #text
    if endMark ~= nil then
        local endPos = text:find(endMark, from, true)
        if endPos == nil then
            return nil
        end
        to = endPos - 1
    end
    return text:sub(from, to)
end

local function shortLabel(value)
    local text = value or ""
    if PROFILE_LABELS[text] ~= nil then
        return PROFILE_LABELS[text]
    end
    text = text:gsub("^.*Audio Controller ", "")
    text = text:gsub("^Play HiFi quality Music ", "")
    text = text:gsub("^HiFi %((.*)%)$", function(inner)
        if inner:find("Headphones", 1, true) then
            return "Headphones"
        end
        if inner:find("Speaker", 1, true) then
            return "Speakers"
        end
        return "HiFi (" .. inner .. ")"
    end)
    text = text:gsub("HDMI / DisplayPort (%d+) Output", "HDMI %1")
    text = text:gsub("[_-]", " ")
    text = text:gsub("%s+", " ")
    text = text:gsub("^%s*(.-)%s*$", "%1")
    return (text:gsub("^%l", string.upper))
end

local function cardName(description)
    local text = description or ""
    return (text:gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1"))
end

local function fetch(callback)
    noctalia.runAsync(SNAPSHOT_CMD, function(result)
        if result.exitCode ~= 0 then
            callback(nil)
            return
        end
        local cards = decoded(part(result.stdout, nil, "__SINKS__"))
        local sinks = decoded(part(result.stdout, "__SINKS__", "__STREAMS__"))
        local streams = decoded(part(result.stdout, "__STREAMS__", nil))
        if type(cards) ~= "table" or type(sinks) ~= "table" or type(streams) ~= "table" then
            callback(nil)
            return
        end

        local state = { cards = {}, sinks = {}, streams = {} }
        for _, card in ipairs(cards) do
            local profiles = {}
            for name, profile in pairs(card.profiles or {}) do
                if type(profile) == "table" then
                    table.insert(profiles, {
                        name = name,
                        label = shortLabel(name),
                        available = profile.available ~= false,
                        priority = profile.priority or 0,
                    })
                end
            end
            table.sort(profiles, function(a, b)
                return a.priority > b.priority
            end)
            local description = (card.properties and card.properties["device.description"]) or card.name
            table.insert(state.cards, {
                name = card.name,
                description = description,
                label = cardName(description),
                activeProfile = card.active_profile,
                profiles = profiles,
            })
        end

        local equalizerIndex = nil
        for _, sink in ipairs(sinks) do
            if sink.name == EQUALIZER_INPUT then
                equalizerIndex = sink.index
            else
                local description = sink.description or sink.name
                table.insert(state.sinks, {
                    index = tostring(sink.index),
                    name = sink.name,
                    label = shortLabel(description),
                })
            end
        end

        local function nodeName(stream)
            return stream.properties and stream.properties["node.name"]
        end
        local equalizedSink = equalizerIndex
        for _, stream in ipairs(streams) do
            if nodeName(stream) == EQUALIZER_OUTPUT then
                equalizedSink = stream.sink
            end
        end

        for _, stream in ipairs(streams) do
            if nodeName(stream) ~= EQUALIZER_OUTPUT then
                local props = stream.properties or {}
                local label = props["application.name"] or props["media.name"] or props["node.name"]
                if label == nil or label == "" then
                    label = "Stream " .. tostring(stream.index)
                end
                local sinkIndex = stream.sink
                if sinkIndex == equalizerIndex then
                    sinkIndex = equalizedSink
                end
                table.insert(state.streams, {
                    index = tostring(stream.index),
                    sinkIndex = tostring(sinkIndex),
                    label = label,
                })
            end
        end

        local counts = {}
        for _, stream in ipairs(state.streams) do
            counts[stream.label] = (counts[stream.label] or 0) + 1
        end
        if #state.streams > 1 then
            for _, stream in ipairs(state.streams) do
                if counts[stream.label] > 1 then
                    stream.label = stream.label .. " (#" .. stream.index .. ")"
                end
            end
        end

        callback(state)
    end, 5000)
end

local function setProfile(card, profile, callback)
    noctalia.runAsync({ "pactl", "set-card-profile", card, profile }, function(result)
        if result.exitCode ~= 0 then
            noctalia.notifyError("Audio profiles", result.stderr or "pactl failed")
            if callback then
                callback(false)
            end
            return
        end
        if callback then
            callback(true)
        end
    end, 5000)
end

local function moveStream(streamIndex, sinkName, callback)
    noctalia.runAsync({ "pactl", "move-sink-input", streamIndex, sinkName }, function(result)
        if result.exitCode ~= 0 then
            noctalia.notifyError("Audio profiles", result.stderr or "pactl failed")
            if callback then
                callback(false)
            end
            return
        end
        if callback then
            callback(true)
        end
    end, 5000)
end

return {
    fetch = fetch,
    setProfile = setProfile,
    moveStream = moveStream,
    shortLabel = shortLabel,
}

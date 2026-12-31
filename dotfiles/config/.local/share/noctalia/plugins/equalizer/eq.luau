--!nonstrict
-- Shared helpers: the saved settings and how they reach the PipeWire filter
-- defined in ~/.config/pipewire/filter-chain.conf.d/equalizer.conf.
local NODE = "effect_input.equalizer"
local BANDS = { "31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k" }
local MAX_DB = 12
local HEADROOM_DB = 6

local function settingsPath()
    local dir = noctalia.pluginDataDir()
    return dir and (dir .. "/settings.json")
end

local function load()
    local settings = { enabled = true, gains = {} }
    local path = settingsPath()
    local raw = path and noctalia.readFile(path)
    local saved = raw and noctalia.json.decode(raw)
    if type(saved) ~= "table" then
        saved = {}
    end
    if saved.enabled == false then
        settings.enabled = false
    end
    local gains = type(saved.gains) == "table" and saved.gains or {}
    for i = 1, #BANDS do
        settings.gains[i] = math.clamp(tonumber(gains[i]) or 0, -MAX_DB, MAX_DB)
    end
    return settings
end

local function save(settings)
    local path = settingsPath()
    if path ~= nil then
        noctalia.writeFile(path, noctalia.json.encode(settings))
    end
end

local function apply(settings, callback)
    local params = {}
    local peak = 0
    for i = 1, #BANDS do
        local gain = settings.enabled and settings.gains[i] or 0
        peak = math.max(peak, gain)
        table.insert(params, string.format('"band_%d:Gain" %.1f', i, gain))
    end
    -- Keep boosts audible up to HEADROOM_DB; only attenuate beyond that so
    -- boosted bands cannot clip.
    local preampDb = -math.max(0, peak - HEADROOM_DB)
    table.insert(params, string.format('"preamp:Mult" %.4f', 10 ^ (preampDb / 20)))
    noctalia.runAsync({
        "pw-cli", "set-param", NODE, "Props",
        "{ params = [ " .. table.concat(params, " ") .. " ] }",
    }, function(result)
        -- pw-cli can exit 0 for a missing node; it echoes the object only on success.
        local ok = result.exitCode == 0 and (result.stdout or ""):find("band_1:Gain", 1, true) ~= nil
        if callback ~= nil then
            callback(ok)
        end
    end)
end

return { BANDS = BANDS, MAX_DB = MAX_DB, load = load, save = save, apply = apply }

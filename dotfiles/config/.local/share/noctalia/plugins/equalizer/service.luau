--!nonstrict
-- The filter starts flat, so restore the saved gains whenever it (re)appears.
local eq = require("./eq.luau")

local function restore()
    eq.apply(eq.load())
end

noctalia.runStream("while :; do echo connected || exit; pactl subscribe; sleep 2; done", function(line)
    if line == "connected" or line:find("'new' on sink #", 1, true) then
        restore()
    end
end)

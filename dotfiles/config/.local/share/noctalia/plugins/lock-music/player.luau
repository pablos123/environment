local COVER_SIZE = 130
local TEXT_WIDTH = 380

desktopWidget.setWantsSecondTicks(true)

local function coverPath(url)
  local path = url:match("^file://(.+)$")
  return path and path:gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
end

local function text(value, size, weight)
  return ui.label({
    text = value,
    fontSize = size,
    fontWeight = weight,
    maxWidth = TEXT_WIDTH,
    maxLines = 1,
    textAlign = "center",
    shadow = true,
  })
end

function update()
  local player = noctalia.mediaPlayer()
  desktopWidget.setVisible(player ~= nil)
  if player == nil then
    return
  end

  local children = {}
  local cover = coverPath(player.artUrl)
  if cover then
    table.insert(children, ui.image({
      path = cover,
      width = COVER_SIZE,
      height = COVER_SIZE,
      radius = 8,
      fit = "cover",
    }))
  end
  table.insert(children, text(player.title, 16, "bold"))
  table.insert(children, text(table.concat(player.artists, ", "), 14, "normal"))
  table.insert(children, ui.row({ gap = 12, align = "center" }, {
    ui.button({ glyph = "player-skip-back", variant = "ghost", onClick = "previous" }),
    ui.button({
      glyph = if player.status == "Playing" then "player-pause" else "player-play",
      variant = "primary",
      onClick = "toggle",
    }),
    ui.button({ glyph = "player-skip-forward", variant = "ghost", onClick = "next" }),
  }))
  desktopWidget.render(ui.column({ gap = 8, align = "center" }, children))
end

function previous()
  noctalia.runAsync("noctalia msg media previous")
end

function toggle()
  noctalia.runAsync("noctalia msg media toggle")
end

function next()
  noctalia.runAsync("noctalia msg media next")
end

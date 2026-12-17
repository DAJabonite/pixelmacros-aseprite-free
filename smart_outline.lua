-- PixelMacros: Smart Pixel Outline (4-way / 8-way, single-step Undo)
local function run_smart_outline()
  local spr = app.activeSprite
  if not spr then app.alert("Open a sprite first.") return end
  local cel = app.activeCel
  if not cel then app.alert("Select a cel with pixel content.") return end
  if cel.layer.isGroup or cel.layer.isTilemap then
    app.alert("Select a normal image layer (groups and tilemaps are not supported).")
    return
  end

  local dlg = Dialog("PixelMacros: Smart Outline")
  dlg:color{ id="col", label="Outline Color:", color=Color{ r=24, g=20, b=37, a=255 } }
  dlg:combobox{ id="mode", label="Connectivity:", option="4-way (clean corners)", options={"4-way (clean corners)", "8-way (thick corners)"} }
  dlg:check{ id="all_frames", label="Apply to all frames on layer", selected=false }
  dlg:button{ id="ok", text="Apply Outline" }
  dlg:button{ id="cancel", text="Cancel" }
  dlg:show()

  local data = dlg.data
  if not data.ok then return end

  local cm = spr.colorMode
  local trans_idx = spr.transparentColor
  local out_px
  if cm == ColorMode.RGB then
    out_px = app.pixelColor.rgba(data.col.red, data.col.green, data.col.blue, data.col.alpha)
  elseif cm == ColorMode.GRAYSCALE then
    local v = math.floor(0.299 * data.col.red + 0.587 * data.col.green + 0.114 * data.col.blue + 0.5)
    out_px = app.pixelColor.graya(v, data.col.alpha)
  elseif cm == ColorMode.INDEXED then
    local idx = Color{ r=data.col.red, g=data.col.green, b=data.col.blue, a=data.col.alpha }.index
    local pal = spr.palettes[1]
    local matched = pal:getColor(idx)
    if matched.red ~= data.col.red or matched.green ~= data.col.green or matched.blue ~= data.col.blue then
      app.alert("Indexed mode: exact outline color not in palette; using nearest palette entry #" .. tostring(idx) .. ".")
    end
    if idx == trans_idx then
      app.alert("Selected outline color maps to the transparent palette index.")
      return
    end
    out_px = idx
  else
    app.alert("Unsupported sprite color mode.")
    return
  end

  local function is_opaque(px)
    if cm == ColorMode.RGB then
      return app.pixelColor.rgbaA(px) > 0
    elseif cm == ColorMode.GRAYSCALE then
      return app.pixelColor.grayaA(px) > 0
    elseif cm == ColorMode.INDEXED then
      return px ~= trans_idx
    end
    return false
  end

  local dirs4 = { {-1,0}, {1,0}, {0,-1}, {0,1} }
  local dirs8 = { {-1,0}, {1,0}, {0,-1}, {0,1}, {-1,-1}, {1,-1}, {-1,1}, {1,1} }
  local dirs = (data.mode == "8-way (thick corners)") and dirs8 or dirs4

  local function outline_cel(target_cel)
    local src = target_cel.image:clone()
    local w, h = src.width, src.height
    local dst = Image(w + 2, h + 2, src.colorMode)
    if cm == ColorMode.INDEXED then
      dst:clear(trans_idx)
    end
    dst:drawImage(src, Point(1, 1))
    for y = 0, h - 1 do
      for x = 0, w - 1 do
        local px = src:getPixel(x, y)
        if is_opaque(px) then
          for _, d in ipairs(dirs) do
            local nx, ny = x + d[1], y + d[2]
            local inside = (nx >= 0 and nx < w and ny >= 0 and ny < h)
            local neighbor_opaque = inside and is_opaque(src:getPixel(nx, ny)) or false
            if not neighbor_opaque then
              dst:drawPixel(nx + 1, ny + 1, out_px)
            end
          end
        end
      end
    end
    target_cel.image = dst
    target_cel.position = Point(target_cel.position.x - 1, target_cel.position.y - 1)
  end

  app.transaction("PixelMacros: Smart Outline", function()
    if data.all_frames then
      for _, c in ipairs(cel.layer.cels) do
        outline_cel(c)
      end
    else
      outline_cel(cel)
    end
  end)
  app.refresh()
end

if not _G.__PIXELMACROS_BUNDLE then
  run_smart_outline()
end
return run_smart_outline

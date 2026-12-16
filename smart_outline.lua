-- PixelMacros: Smart Pixel Outline (4-way / 8-way, single-step Undo)
local function run_smart_outline()
  local spr = app.activeSprite
  if not spr then app.alert("Open a sprite first.") return end
  local cel = app.activeCel
  if not cel then app.alert("Select a cel with pixel content.") return end

  local dlg = Dialog("PixelMacros: Smart Outline")
  dlg:color{ id="col", label="Outline Color:", color=Color{ r=24, g=20, b=37, a=255 } }
  dlg:combobox{ id="mode", label="Connectivity:", option="4-way (clean corners)", options={"4-way (clean corners)", "8-way (thick corners)"} }
  dlg:check{ id="all_frames", label="Apply to all frames on layer", selected=false }
  dlg:button{ id="ok", text="Apply Outline" }
  dlg:button{ id="cancel", text="Cancel" }
  dlg:show()

  local data = dlg.data
  if not data.ok then return end

  local dirs4 = { {-1,0}, {1,0}, {0,-1}, {0,1} }
  local dirs8 = { {-1,0}, {1,0}, {0,-1}, {0,1}, {-1,-1}, {1,-1}, {-1,1}, {1,1} }
  local dirs = (data.mode == "8-way (thick corners)") and dirs8 or dirs4
  local out_px = app.pixelColor.rgba(data.col.red, data.col.green, data.col.blue, data.col.alpha)

  local function outline_cel(target_cel)
    local src = target_cel.image:clone()
    local w, h = src.width, src.height
    local dst = Image(w + 2, h + 2, src.colorMode)
    dst:drawImage(src, Point(1, 1))
    for y = 0, h - 1 do
      for x = 0, w - 1 do
        local px = src:getPixel(x, y)
        if app.pixelColor.rgbaA(px) > 0 then
          for _, d in ipairs(dirs) do
            local nx, ny = x + d[1], y + d[2]
            local inside = (nx >= 0 and nx < w and ny >= 0 and ny < h)
            local neighbor_a = inside and app.pixelColor.rgbaA(src:getPixel(nx, ny)) or 0
            if neighbor_a == 0 then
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

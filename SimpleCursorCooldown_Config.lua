-- Simple Cursor Cooldown - Config UI
-- Author: sbonev.com
-- Slash command: /sccd

local function DB()
  return SimpleCursorCooldown.GetDB()
end

local SOUND_OPTIONS = {
  { id = 847,   name = "Denial (subtle)" },
  { id = 13832, name = "Denied (hard)" },
  { id = 8959,  name = "Warning blip" },
  { id = 89,    name = "Checkbox click" },
  { id = nil,   name = "No sound" },
}

local panel = CreateFrame("Frame", "SimpleCursorCooldownConfig", UIParent, "BasicFrameTemplateWithInset")
panel:SetSize(400, 310)
panel:SetPoint("CENTER")
panel:Hide()
panel:SetMovable(true)
panel:EnableMouse(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart", panel.StartMoving)
panel:SetScript("OnDragStop", panel.StopMovingOrSizing)

panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
panel.title:SetPoint("LEFT", panel.TitleBg, "LEFT", 8, 0)
panel.title:SetText("Simple Cursor Cooldown  •  sbonev.com")

local function Slider(name, label, minV, maxV, step, y)
  local s = CreateFrame("Slider", name, panel, "OptionsSliderTemplate")
  s:SetPoint("TOPLEFT", 16, y)
  s:SetWidth(300)
  s:SetMinMaxValues(minV, maxV)
  s:SetValueStep(step)
  s:SetObeyStepOnDrag(true)
  _G[name.."Low"]:SetText(minV)
  _G[name.."High"]:SetText(maxV)
  _G[name.."Text"]:SetText(label)
  s.val = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  s.val:SetPoint("LEFT", s, "RIGHT", 10, 0)
  return s
end

local enabled = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
enabled:SetPoint("TOPLEFT", 16, -36)
enabled.Text:SetText("Enable")

local offX = Slider("SCCD_OffX", "Offset X", -200, 200, 1, -78)
local offY = Slider("SCCD_OffY", "Offset Y", -200, 200, 1, -128)
local size = Slider("SCCD_Size", "Icon Size", 16, 96, 1, -178)

local dd = CreateFrame("Frame", "SCCD_SoundDD", panel, "UIDropDownMenuTemplate")
dd:SetPoint("TOPLEFT", 0, -220)

local test = CreateFrame("Button", nil, panel, "GameMenuButtonTemplate")
test:SetSize(90, 24)
test:SetPoint("BOTTOMLEFT", 16, 14)
test:SetText("Test")

local close = CreateFrame("Button", nil, panel, "GameMenuButtonTemplate")
close:SetSize(90, 24)
close:SetPoint("BOTTOMRIGHT", -16, 14)
close:SetText("Close")

local function Refresh()
  local db = DB()
  enabled:SetChecked(db.enabled)
  offX:SetValue(db.offsetX); offX.val:SetText(db.offsetX)
  offY:SetValue(db.offsetY); offY.val:SetText(db.offsetY)
  size:SetValue(db.size);   size.val:SetText(db.size)

  for _, o in ipairs(SOUND_OPTIONS) do
    if o.id == db.soundId then
      UIDropDownMenu_SetText(dd, o.name)
      break
    end
  end
end

enabled:SetScript("OnClick", function(self)
  DB().enabled = self:GetChecked()
end)

for _, s in ipairs({ offX, offY, size }) do
  s:SetScript("OnValueChanged", function(self, v)
    v = math.floor(v + 0.5)
    if self == offX then DB().offsetX = v
    elseif self == offY then DB().offsetY = v
    else DB().size = v end
    self.val:SetText(v)
  end)
end

UIDropDownMenu_Initialize(dd, function(_, level)
  for _, o in ipairs(SOUND_OPTIONS) do
    local info = UIDropDownMenu_CreateInfo()
    info.text = o.name
    info.func = function()
      DB().soundId = o.id
      UIDropDownMenu_SetText(dd, o.name)
      if o.id then PlaySound(o.id, "SFX") end
    end
    UIDropDownMenu_AddButton(info, level)
  end
end)

test:SetScript("OnClick", function() SimpleCursorCooldown.Test() end)
close:SetScript("OnClick", function() panel:Hide() end)

SLASH_SCCD1 = "/sccd"
SlashCmdList["SCCD"] = function()
  if panel:IsShown() then
    panel:Hide()
  else
    Refresh()
    panel:Show()
  end
end
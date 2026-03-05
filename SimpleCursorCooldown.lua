-- Simple Cursor Cooldown
-- Author: sbonev.com
-- Retail 12.0 / Midnight-safe
-- Cursor-following cooldown icon with fade-in / fade-out + denial sound
-- Configurable via /sccd

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")

-- =========================
-- Defaults
-- =========================
local DEFAULTS = {
  enabled = true,
  offsetX = 28,
  offsetY = 20,
  size = 36,
  soundId = 847,
  showFor = 2.25,
  fadeInDuration = 0.15,
  fadeDuration = 0.45,
  soundThrottle = 0.35,
}

-- =========================
-- Runtime state
-- =========================
local lastSlot, lastSlotTime = nil, 0
local SLOT_WINDOW = 0.40

SimpleCursorCooldown = SimpleCursorCooldown or {}
SimpleCursorCooldown._defaults = DEFAULTS

local function MergeDefaults(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then dst[k] = v end
  end
end

local function GetDB()
  SimpleCursorCooldownDB = SimpleCursorCooldownDB or {}
  MergeDefaults(SimpleCursorCooldownDB, DEFAULTS)
  return SimpleCursorCooldownDB
end

SimpleCursorCooldown.GetDB = GetDB

-- =========================
-- Cooldown error detection
-- =========================
local function IsCooldownError(msg)
  if not msg then return false end
  if _G.SPELL_FAILED_NOT_READY and msg == _G.SPELL_FAILED_NOT_READY then return true end
  if _G.ERR_SPELL_COOLDOWN and msg == _G.ERR_SPELL_COOLDOWN then return true end
  if _G.ERR_ABILITY_COOLDOWN and msg == _G.ERR_ABILITY_COOLDOWN then return true end

  msg = tostring(msg):lower()
  return msg:find("cooldown", 1, true) or msg:find("not ready", 1, true)
end

-- =========================
-- Popup frame
-- =========================
local popup = CreateFrame("Frame", "SimpleCursorCooldownFrame", UIParent)
popup:SetFrameStrata("TOOLTIP")
popup:Hide()

popup.icon = popup:CreateTexture(nil, "ARTWORK")
popup.icon:SetAllPoints(true)

popup.cd = CreateFrame("Cooldown", nil, popup, "CooldownFrameTemplate")
popup.cd:SetAllPoints(true)
if popup.cd.SetHideCountdownNumbers then
  popup.cd:SetHideCountdownNumbers(false)
end

popup.bg = popup:CreateTexture(nil, "BACKGROUND")
popup.bg:SetAllPoints(true)
popup.bg:SetColorTexture(0, 0, 0, 0.35)

popup.border = popup:CreateTexture(nil, "OVERLAY")
popup.border:SetAllPoints(true)
popup.border:SetColorTexture(1, 1, 1, 0.15)

-- =========================
-- Fade state
-- =========================
local follow = false
local showStartedAt = 0
local hideAt = 0
local lastSoundAt = 0

local function ApplySize()
  popup:SetSize(GetDB().size, GetDB().size)
end

local function UpdatePosition()
  local db = GetDB()
  local x, y = GetCursorPosition()
  local scale = UIParent:GetEffectiveScale()
  x, y = x / scale, y / scale

  popup:ClearAllPoints()
  popup:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x + db.offsetX, y + db.offsetY)
end

popup:SetScript("OnUpdate", function()
  if not follow then return end

  UpdatePosition()

  local db = GetDB()
  local now = GetTime()

  if now >= hideAt then
    follow = false
    popup:Hide()
    return
  end

  -- Fade in
  if db.fadeInDuration > 0 then
    local endIn = showStartedAt + db.fadeInDuration
    if now < endIn then
      popup:SetAlpha((now - showStartedAt) / db.fadeInDuration)
      return
    end
  end

  -- Fade out
  if db.fadeDuration > 0 then
    local startOut = hideAt - db.fadeDuration
    if now >= startOut then
      popup:SetAlpha(1 - ((now - startOut) / db.fadeDuration))
      return
    end
  end

  popup:SetAlpha(1)
end)

local function PlaySoundOnce()
  local db = GetDB()
  if not db.soundId then return end

  local now = GetTime()
  if now - lastSoundAt < db.soundThrottle then return end
  lastSoundAt = now

  pcall(PlaySound, db.soundId, "SFX")
end

local function ShowForSlot(slot)
  local db = GetDB()
  if not db.enabled or not slot then return end

  local tex = GetActionTexture(slot)
  if not tex then return end
  popup.icon:SetTexture(tex)

  local ok, start, duration = pcall(GetActionCooldown, slot)
  if ok then
    pcall(function()
      popup.cd:Clear()
      popup.cd:SetCooldown(start, duration)
    end)
  end

  ApplySize()
  PlaySoundOnce()

  showStartedAt = GetTime()
  hideAt = showStartedAt + db.showFor

  follow = true
  popup:SetAlpha(0)
  popup:Show()
end

function SimpleCursorCooldown.Test()
  if not GetDB().enabled then return end

  popup.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
  popup.cd:Clear()

  ApplySize()
  PlaySoundOnce()

  showStartedAt = GetTime()
  hideAt = showStartedAt + GetDB().showFor

  follow = true
  popup:SetAlpha(0)
  popup:Show()
end

-- =========================
-- Hooks & events
-- =========================
local function HookUseAction()
  hooksecurefunc("UseAction", function(slot)
    lastSlot = slot
    lastSlotTime = GetTime()
  end)
end

f:SetScript("OnEvent", function(_, event, ...)
  if event == "PLAYER_LOGIN" then
    GetDB()
    HookUseAction()
    f:RegisterEvent("UI_ERROR_MESSAGE")
    ApplySize()
  elseif event == "UI_ERROR_MESSAGE" then
    local _, msg = ...
    if IsCooldownError(msg)
      and lastSlot
      and (GetTime() - lastSlotTime) <= SLOT_WINDOW then
      ShowForSlot(lastSlot)
    end
  end
end)
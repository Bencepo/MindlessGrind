-- Mindless Grind: the small round symbol
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Display only and no part of the secure button, so it may move, hide and change in combat. It comes
-- with the first press and fades after a few seconds without one. It stays while the macro is missing.

local ADDON, ns = ...
local GetTime, InCombatLockdown = GetTime, InCombatLockdown
local Symbol = {}
ns.Symbol = Symbol

local PAUSE, FADE, NOTE, TURN = 5, 0.6, 4, 1.4 -- seconds
local ICONS = "Interface\\AddOns\\" .. ADDON .. "\\Icons\\"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local SIZE = 44

local f, UI
local till, noteTill, noted, turnAt = 0, 0, nil, nil
local hint, editing, moving, off = nil, false, false, false
local errand -- a reason to visit a vendor

local function now() return GetTime() end

-- Keeps the symbol on screen for a while.
function Symbol.Touch(seconds) till = math.max(till, now() + (seconds or PAUSE)) end

local function place()
	local p = ns.db.symbol
	f:ClearAllPoints()
	if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER", UIParent, "CENTER", 0, -180) end
end

function Symbol.Layout()
	if not f then return end
	f:SetScale(ns.db.size / SIZE)
	place()
end

local function save()
	local p, _, rp, x, y = f:GetPoint()
	ns.db.symbol = { p, rp, x, y }
end

-- The text beside the symbol, on the side with more room.
local function setNote(text, bag)
	local n = f.note
	if n.said == text then return end
	n.said = text
	n:SetShown(text ~= nil)
	if not text then return end
	n.text:SetText(text)
	n.bag:SetShown(bag)
	n.text:ClearAllPoints()
	n.text:SetPoint("LEFT", bag and 27 or 9, 0)
	n:SetWidth(math.ceil(n.text:GetStringWidth()) + (bag and 36 or 18))
	n:ClearAllPoints()
	local x = f:GetCenter()
	if x and x * f:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 then
		n:SetPoint("RIGHT", f, "LEFT", -8, 0)
	else
		n:SetPoint("LEFT", f, "RIGHT", 8, 0)
	end
end

function Symbol.Note(text)
	noteTill, noted = now() + NOTE, text
	setNote(text, false)
	Symbol.Touch(NOTE)
end

-- What is missing (the macro); nil: all set. Stays until it is solved.
function Symbol.Hint(text) hint = text end

-- Something for the vendor: shown with the symbol, out of combat. It brings the symbol up once.
function Symbol.Errand(text)
	if text and not errand then Symbol.Touch() end
	errand = text
end

-- hidden: switched off by the player, or not needed with the macro on the bar
function Symbol.Off(hidden) off = hidden end

function Symbol.Paint(texture, idle, key)
	f.icon:SetTexture(texture or ICONS .. "logo")
	f.icon:SetDesaturated(idle)
	f.key:SetText(key or "")
end

local paused
-- left: seconds until the streak ends, all of the window after a kill
function Symbol.Streak(n, window, left)
	f.streak:SetText(n >= 2 and "x" .. n or "")
	f.clock:SetShown(n >= 2)
	f.ring:SetAlpha(n >= 2 and 0.25 or 1)
	if n >= 2 then
		paused = nil
		Symbol.Clock(left or window, window, InCombatLockdown())
		Symbol.Touch()
	end
end

-- The ring runs down until the streak ends; it stands still in combat.
function Symbol.Clock(left, window, stop)
	if paused == stop or not f.clock:IsShown() then return end
	paused = stop
	f.clock:SetCooldown(now() - (window - left), window)
	if stop then f.clock:Pause() else f.clock:Resume() end
end

function Symbol.Spin()
	turnAt = now()
	f.skull:Show()
	f.icon:Hide()
	for _, e in ipairs(f.eyes) do e:Show() end
	Symbol.Touch()
end

local function animate()
	local t = now()
	local a = (editing or hint) and 1 or math.min(math.max((till + FADE - t) / FADE, 0), 1)
	f:SetAlpha(a * ns.db.alpha)
	if turnAt then
		local p = math.min((t - turnAt) / TURN, 1)
		local angle = -2 * math.pi * p * p * (3 - 2 * p) -- starts and ends gently
		for _, e in ipairs(f.eyes) do e:SetRotation(angle) end
		if t - turnAt > NOTE then
			turnAt = nil
			f.skull:Hide()
			for _, e in ipairs(f.eyes) do e:Hide() end
			f.icon:Show()
		end
	end
end

-- Called often, also while the symbol is hidden.
function Symbol.Tick()
	local t = now()
	if f:IsShown() and f:IsMouseOver() then Symbol.Touch(1) end
	local brief = t < noteTill and noted or nil
	local bag = not (brief or hint) and not InCombatLockdown() and errand or nil
	setNote(brief or hint or bag, bag ~= nil)
	f:SetShown(editing or moving or not off and (hint ~= nil or t < till + FADE))
end

function Symbol.Create(T, actions)
	UI = ns.UI
	local art = UI:Art(ADDON)
	f = CreateFrame("Frame", "MindlessGrindSymbol", UIParent)
	Symbol.frame = f
	f:SetSize(SIZE, SIZE)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function()
		if ns.db.locked then return end
		moving = true
		f:StartMoving()
	end)
	f:SetScript("OnDragStop", function()
		if not moving then return end
		moving = false
		f:StopMovingOrSizing()
		UI:Snap(f)
		save()
		f.note.said = nil -- maybe the other side now
	end)
	f:SetScript("OnMouseUp", function(_, mouse)
		if moving then return end
		if mouse == "RightButton" then actions.settings() elseif hint then actions.macro() else actions.click() end
	end)
	f:SetScript("OnEnter", function() actions.tip(f) end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	f:SetScript("OnUpdate", animate)

	local function round(layer, file, inset)
		local tex = f:CreateTexture(nil, layer)
		tex:SetTexture(file)
		tex:SetPoint("TOPLEFT", inset, -inset)
		tex:SetPoint("BOTTOMRIGHT", -inset, inset)
		return tex
	end
	local back = round("BACKGROUND", art .. "circle", 1)
	back:SetVertexColor(0.07, 0.055, 0.045)
	f.icon = round("ARTWORK", ICONS .. "logo", 3)
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local mask = f:CreateMaskTexture()
	mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(f.icon)
	f.icon:AddMaskTexture(mask)
	f.skull = round("ARTWORK", ICONS .. "skull", 1)
	f.skull:Hide()
	f.eyes = {}
	local w = SIZE - 2
	for i, x in ipairs({ -64, 64 }) do -- the logo is drawn on 512 x 512, the eyes sit at 192 and 320, 240 from the top
		local e = f:CreateTexture(nil, "ARTWORK", nil, 2)
		e:SetTexture(ICONS .. "eye")
		e:SetSize(w * 96 / 512, w * 96 / 512)
		e:SetPoint("CENTER", w * x / 512, w * 16 / 512)
		e:Hide()
		f.eyes[i] = e
	end
	f.ring = round("OVERLAY", art .. "ring", 0)
	f.clock = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
	f.clock:SetAllPoints()
	f.clock:SetDrawEdge(false)
	f.clock:SetDrawBling(false)
	f.clock:SetHideCountdownNumbers(true)
	f.clock.noCooldownCount = true -- no numbers from cooldown addons
	f.clock:EnableMouse(false)
	f.clock:Hide()
	local top = CreateFrame("Frame", nil, f) -- texts above the ring
	top:SetAllPoints()
	top:SetFrameLevel(f.clock:GetFrameLevel() + 2)
	f.key = top:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	f.key:SetPoint("BOTTOM", 0, -1)
	f.streak = top:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
	f.streak:SetPoint("CENTER", f, "TOPRIGHT", -3, -5)

	local n = CreateFrame("Frame", nil, f)
	n:SetHeight(24)
	n:SetFrameStrata("HIGH") -- never below the bars it may reach over
	UI:Skin(n, T, { alpha = 0.92 })
	n.text = n:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	n.bag = UI:ArtTex(n, art, "basket", "ARTWORK", 14, T.accent)
	n.bag:ClearAllPoints()
	n.bag:SetPoint("LEFT", 8, 0)
	n:Hide()
	f.note = n

	UI:OnLook(f, function()
		local c = T.accent
		f.ring:SetVertexColor(c[1], c[2], c[3], 1)
		f.clock:SetSwipeTexture(art .. "ring", c[1], c[2], c[3], 1)
		for _, e in ipairs(f.eyes) do e:SetVertexColor(c[1], c[2], c[3]) end
	end)
	f:Hide()
	Symbol.Layout()

	UI:EditMode(f, { addon = ADDON, label = "Mindless Grind", theme = T,
		onEnter = function() editing = true f:Show() end,
		onExit = function() editing = false end,
		onMoved = function() save() f.note.said = nil end,
		sliders = { Symbol.SizeSlider, Symbol.AlphaSlider } })
end

local L = ns.L
-- { label, min, max, step, get, set, format, tip }: for Edit Mode and the settings
Symbol.SizeSlider = { L["Size"], 28, 88, 2, function() return ns.db.size end, function(v) ns.db.size = v Symbol.Layout() end }
Symbol.AlphaSlider = { L["Opacity"], 20, 100, 5, function() return math.floor(ns.db.alpha * 100 + 0.5) end,
	function(v) ns.db.alpha = v / 100 end, function(v) return v .. " %" end }

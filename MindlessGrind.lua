-- Mindless Grind
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- The secure button, its panel and the settings. What a press does is in Loop.lua.

local ADDON, ns = ...
local ipairs, pairs, pcall, type = ipairs, pairs, pcall, type
local InCombatLockdown = InCombatLockdown
local L, Loop = ns.L, ns.Loop

local VERSION = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version") or ""
if VERSION:find("@") then VERSION = "dev" end
local BUG_URL = "https://github.com/Bencepo/MindlessGrind/issues/new/choose"
local SITE = "https://bencepo.github.io/"
local ACCENT = { 0.96, 0.47, 0.36 } -- the coral of the logo
ns.PREFIX = "|cfff5785cMindless Grind:|r "
local PREFIX = ns.PREFIX
local BINDING = "CLICK MindlessGrindButton:LeftButton"
local LOGO = "Interface\\AddOns\\MindlessGrind\\Icons\\logo"
local W, H, H_SMALL, BTN = 350, 214, 104, 72

BINDING_HEADER_MINDLESSGRIND = "Mindless Grind"
_G["BINDING_NAME_" .. BINDING] = L["The one button"]

local DEFAULTS = {
	scale = 1, hidden = false, compact = false, locked = false,
	lootPause = 2,       -- seconds after a fight in which presses do nothing, to loot
	readySound = "none", -- played when a fight ends
	spec = "auto",       -- or 1, 2, 3: the talent tree to play as
	spells = {},         -- [spellID] = false/true: the switches of spells and buffs
	points = 3,          -- builders before the finisher (rogue, cat)
	stealth = true, pocket = true, opener = "auto", builder = "auto", -- rogue
	prowl = false, form = "cat", -- druid
	pet = true, petSpell = "auto", -- hunter, warlock
	wand = true,         -- casters
	smart = true,        -- slow spells only when the fight lasts long enough
	learned = false,     -- play the list learned from fights by hand
	learn = {},          -- see Learn.lua
	fights = {},         -- ["Name - Realm"][kind of enemy] = seconds until it is dead
	minimap = {},
}

local db, UI, T
local panel, button, settingsWin, LDBIcon, events
local buildPending, layoutPending, moving = false, false, false
local editMode = false

---------------------------------------------------------------------------
-- The secure button
---------------------------------------------------------------------------

-- text: a macro for this press; nil: the fight macro. Out of combat only.
local function Arm(text)
	if InCombatLockdown() then return end
	if not text and Loop.Sync(nil) then
		-- as a real macro, so key and action bar share the place in the cast sequence
		button:SetAttribute("macrotext1", nil)
		button:SetAttribute("macro1", Loop.fight.index)
	else
		button:SetAttribute("macro1", nil)
		button:SetAttribute("macrotext1", text or Loop.fight.text)
	end
end

local function Build()
	buildPending = not Loop.Build()
end

local function PreClick(_, mouse)
	if mouse == "LeftButton" then ns.Learn.Pressed() end
	if mouse ~= "LeftButton" or InCombatLockdown() then return end
	if editMode then Arm("") return end
	local step, id, text, _, key = Loop.Decide()
	Arm(text)
	Loop.Pressed(step, id, key)
end

---------------------------------------------------------------------------
-- The macro on the action bar
---------------------------------------------------------------------------

local BARS = { { 1, "ACTIONBUTTON" }, { 25, "MULTIACTIONBAR3BUTTON" }, { 37, "MULTIACTIONBAR4BUTTON" }, { 49, "MULTIACTIONBAR2BUTTON" },
	{ 61, "MULTIACTIONBAR1BUTTON" }, { 145, "MULTIACTIONBAR5BUTTON" }, { 157, "MULTIACTIONBAR6BUTTON" }, { 169, "MULTIACTIONBAR7BUTTON" } }
local onBar, barKey -- the macro is on a bar; the key of that slot

local actionText = C_ActionBar and C_ActionBar.GetActionText or GetActionText

local function IsOurs(slot)
	local ok, kind = pcall(GetActionInfo, slot)
	if not ok or kind ~= "macro" then return false end
	local ok2, text = pcall(actionText, slot)
	return ok2 and text == "Mindless"
end

local function ScanBars()
	onBar, barKey = false, nil
	for slot = 1, 180 do
		if IsOurs(slot) then
			onBar = true
			for _, b in ipairs(BARS) do
				if slot >= b[1] and slot < b[1] + 12 then barKey = barKey or GetBindingKey(b[2] .. (slot - b[1] + 1)) end
			end
			-- the bear, cat and stealth pages of the main bar use its keys
			if slot > 72 and slot < 121 then barKey = barKey or GetBindingKey("ACTIONBUTTON" .. ((slot - 1) % 12 + 1)) end
		end
	end
end

local shown = {} -- the step the macro was set to last

local function MacroPressed()
	ns.Learn.Pressed()
	if not InCombatLockdown() and shown.step then Loop.Pressed(shown.step, shown.id, shown.key) end
end

local function TakeMacro()
	if InCombatLockdown() then print(PREFIX .. L["Not in combat."]) return end
	Loop.Build()
	if Loop.fight.index then
		PickupMacro(Loop.fight.index)
		print(PREFIX .. L["The macro is on your cursor: drop it on your action bar."])
	end
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------

local function Theme()
	return UI:ApplyStyle({ accent = { ACCENT[1], ACCENT[2], ACCENT[3], 1 } }, db.style, UI:Look(db))
end

local function KeyText()
	local key = GetBindingKey(BINDING) or barKey
	return key and (GetBindingText and GetBindingText(key, "KEY_", true) or key) or nil
end

-- The panel holds a secure button: it cannot be moved, sized or hidden in combat.
local function Layout()
	if not panel then return end
	if InCombatLockdown() then layoutPending = true return end
	layoutPending = false
	panel:SetScale(db.scale)
	panel:SetSize(db.compact and BTN + 32 or W, db.compact and H_SMALL or H)
	panel:ClearAllPoints()
	local p = db.point
	if p then panel:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else panel:SetPoint("CENTER", UIParent, "CENTER", 0, -220) end
	button:ClearAllPoints()
	button:SetPoint("TOP", 0, db.compact and -16 or -44)
	panel.full:SetShown(not db.compact)
	panel:SetShown(not db.hidden or editMode)
end

local function SavePosition()
	local p, _, rp, x, y = panel:GetPoint()
	db.point = { p, rp, x, y }
end

local function StopMoving()
	if not moving then return end
	moving = false
	panel:StopMovingOrSizing()
	UI:Snap(panel)
	SavePosition()
end

local cells = {}
local function BuildSteps()
	if not panel then return end
	local list = Loop.Steps()
	local gap, side = 6, 12
	local w = (W - 2 * side - gap * (#list - 1)) / #list
	for i, s in ipairs(list) do
		local c = cells[i]
		if not c then
			c = CreateFrame("Frame", nil, panel.full)
			UI:Skin(c, T, { alpha = 0.6 })
			c.text = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			c.text:SetPoint("BOTTOM", 0, 5)
			cells[i] = c
		end
		if c.icon then c.icon:Hide() end
		c.icons = c.icons or {}
		c.icons[s[2]] = c.icons[s[2]] or UI:ArtTex(c, UI:Art(ADDON), s[2], "ARTWORK", 16, T.muted)
		c.icon = c.icons[s[2]]
		c.icon:ClearAllPoints()
		c.icon:SetPoint("TOP", 0, -6)
		c.icon:Show()
		c.key = s[1]
		c.on = nil
		c.text:SetText(s[3])
		c:SetSize(w, 40)
		c:ClearAllPoints()
		c:SetPoint("BOTTOMLEFT", side + (i - 1) * (w + gap), 10)
		c:Show()
	end
	for i = #list + 1, #cells do cells[i]:Hide() end
end

local HINT = {
	stealth = L["Go into Stealth"], target = L["Find a target"], pocket = L["Pick the pocket"],
	opener = L["Open the fight"], fight = L["Fight"], prep = L["Get ready"],
	loot = L["Loot"],
}

local function FightIcon()
	local id
	if Loop.fight.index then
		local ok, v = pcall(GetMacroSpell, Loop.fight.index)
		if ok and not (issecretvalue and issecretvalue(v)) then id = v end
	end
	return id or Loop.main
end

local function Paint(step, id, why)
	if step == "fight" then id = FightIcon() end
	local tex = id and C_Spell.GetSpellTexture(id)
	button.icon:SetTexture(tex or LOGO)
	button.icon:SetDesaturated(step == "idle" or step == "loot")
	local key = KeyText()
	button.key:SetText(key or "")
	if db.compact then return end
	if not key and not onBar then
		panel.next:SetText(L["Right-click the button to get your macro"])
	else
		panel.next:SetText(why or (step == "fight" and L["Fight"]) or (id and Loop.Name(id)) or HINT[step] or "")
	end
	for _, c in ipairs(cells) do
		local on = c.key == step
		if c.on ~= on and c:IsShown() then
			c.on = on
			local col = on and T.accent or T.muted
			c.icon:SetVertexColor(col[1], col[2], col[3], 1)
			c.text:SetTextColor(col[1], col[2], col[3])
			local line = on and T.accent or T.line
			c:SetBackdropBorderColor(line[1], line[2], line[3], 1)
		end
	end
end

-- The loop's clock, also while the panel is hidden: the macro follows the step.
local since = 0
local function Soon() since = 1 end
local function Tick(_, elapsed)
	since = since + elapsed
	if since < 0.1 then return end
	since = 0
	Loop.Watch()
	if not InCombatLockdown() then Loop.Adapt() end
	local step, id, text, why, key = Loop.Decide()
	shown.step, shown.id, shown.key = step, id, key
	if not InCombatLockdown() then Loop.Sync(text) end
	if panel:IsShown() then Paint(step, id, why) end
end

local function PaintSpot()
	local spot = GetSubZoneText()
	if not spot or spot == "" then spot = GetZoneText() or "" end
	panel.spot.text:SetText(spot)
end

local ToggleSettings

local function Tip(owner, title, ...)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title, 1, 1, 1)
	for _, line in ipairs({ ... }) do GameTooltip:AddLine(line, 0.8, 0.8, 0.8, true) end
	GameTooltip:Show()
end

local function Create()
	T = Theme()
	panel = CreateFrame("Frame", "MindlessGrindPanel", UIParent)
	panel.T, panel.art = T, UI:Art(ADDON)
	panel:SetMovable(true)
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:RegisterForDrag("LeftButton")
	UI:Skin(panel, T, { alpha = 0.92, top = true })
	panel:SetScript("OnDragStart", function()
		if db.locked or InCombatLockdown() then return end
		moving = true
		panel:StartMoving()
	end)
	panel:SetScript("OnDragStop", function() if not InCombatLockdown() then StopMoving() end end)

	local full = CreateFrame("Frame", nil, panel)
	full:SetAllPoints()
	full.T, full.art = T, panel.art
	panel.full = full
	local logo = full:CreateTexture(nil, "ARTWORK")
	logo:SetTexture(LOGO)
	logo:SetSize(24, 24)
	logo:SetPoint("TOPLEFT", 10, -9)
	local title = full:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	UI:TitleFont(title, ADDON, 14, "GameFontNormal")
	title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
	title:SetText("Mindless Grind")
	title:SetTextColor(T.accent[1], T.accent[2], T.accent[3])
	local gear = UI:RoundButton(full, "gear", 22, L["Settings"], nil, function() ToggleSettings() end)
	gear:ClearAllPoints()
	gear:SetPoint("TOPRIGHT", -9, -9)

	-- the spot; a click opens Bonanza's list
	local spot = CreateFrame("Button", nil, full)
	spot:SetPoint("LEFT", title, "RIGHT", 10, 0)
	spot:SetPoint("RIGHT", gear, "LEFT", -8, 0)
	spot:SetHeight(26)
	spot.text = spot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	spot.text:SetAllPoints()
	spot.text:SetJustifyH("RIGHT")
	spot.text:SetWordWrap(true) -- long names take a second line
	spot.text:SetTextColor(T.muted[1], T.muted[2], T.muted[3])
	spot:SetScript("OnClick", function()
		local open = SlashCmdList.BONANZAFARM
		if open then open("spots") else print(PREFIX .. L["Install Bonanza to pick farm spots for your level here."]) end
	end)
	spot:SetScript("OnEnter", function(self)
		Tip(self, self.text:GetText() or "", SlashCmdList.BONANZAFARM and L["Click: Bonanza's farm spots for your level"]
			or L["With the addon Bonanza, a click here lists farm spots for your level."])
	end)
	spot:SetScript("OnLeave", GameTooltip_Hide)
	panel.spot = spot

	panel.next = full:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	panel.next:SetPoint("TOP", 0, -128)
	panel.next:SetWidth(W - 24)

	button = CreateFrame("Button", "MindlessGrindButton", panel, "SecureActionButtonTemplate")
	button:SetSize(BTN, BTN)
	-- acts on the down press only: one press, one action, no matter what the player's key setting is
	button:RegisterForClicks("LeftButtonDown", "RightButtonDown")
	button:SetAttribute("useOnKeyDown", true)
	button:SetAttribute("type1", "macro")
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetPoint("TOPLEFT", 4, -4)
	button.icon:SetPoint("BOTTOMRIGHT", -4, 4)
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local mask = button:CreateMaskTexture()
	mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(button.icon)
	button.icon:AddMaskTexture(mask)
	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetTexture(panel.art .. "ring")
	ring:SetAllPoints()
	ring:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)
	button.key = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	button.key:SetPoint("BOTTOM", 0, 8)
	button:SetScript("PreClick", PreClick)
	button:SetScript("PostClick", function(_, mouse)
		if mouse == "RightButton" then ToggleSettings() end
	end)
	button:SetScript("OnEnter", function(self)
		Tip(self, "Mindless Grind", L["Build: %s"]:format(ns.Talents.Name(ns.Talents.Spec())), L["Press again and again: each press does the next step."], L["Right-click: settings and key"])
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)

	BuildSteps()
	Layout()
	PaintSpot()
end

---------------------------------------------------------------------------
-- The key
---------------------------------------------------------------------------

local MODS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local catcher

local function BindKey(key)
	if InCombatLockdown() then print(PREFIX .. L["Not in combat."]) return end
	local old = { GetBindingKey(BINDING) }
	for _, k in ipairs(old) do SetBinding(k) end
	SetBindingClick(key, "MindlessGrindButton", "LeftButton")
	SaveBindings(GetCurrentBindingSet())
	print(PREFIX .. L["Your key: %s"]:format(KeyText() or key))
	if settingsWin then settingsWin:Refresh() end
end

local function Caught(key)
	catcher:Hide()
	if key == "ESCAPE" then return end
	key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
	local action = GetBindingAction(key)
	if action and action ~= "" and action ~= BINDING then
		UI:Confirm(T, { title = "Mindless Grind", key = "bind",
			text = L["%s is used for: %s. Use it for Mindless Grind instead?"]:format(key, _G["BINDING_NAME_" .. action] or action),
			accept = L["Use it"], onAccept = function() BindKey(key) end })
	else
		BindKey(key)
	end
end

local function CatchKey()
	if InCombatLockdown() then print(PREFIX .. L["Not in combat."]) return end
	if not catcher then
		catcher = CreateFrame("Frame", nil, UIParent)
		catcher:SetFrameStrata("FULLSCREEN_DIALOG")
		catcher:SetSize(320, 90)
		catcher:SetPoint("CENTER")
		UI:Skin(catcher, T, { alpha = 1, top = true })
		local fs = catcher:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		fs:SetPoint("CENTER")
		fs:SetWidth(290)
		fs:SetText(L["Press the key for Mindless Grind, or turn the mouse wheel over this box. Escape cancels."])
		catcher:EnableKeyboard(true)
		catcher:EnableMouse(true)
		catcher:EnableMouseWheel(true)
		catcher:SetScript("OnKeyDown", function(_, key) if not MODS[key] then Caught(key) end end)
		catcher:SetScript("OnMouseWheel", function(_, d) Caught(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
		catcher:SetScript("OnMouseDown", function(_, b)
			local n = b == "MiddleButton" and "3" or b:match("^Button(%d+)$")
			if n then Caught("BUTTON" .. n) end
		end)
		catcher:Hide()
	end
	catcher:Show()
end

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------

local function Bool(key, after)
	return function() return db[key] end, function(v) db[key] = v and true or false after() end
end

local function LoopChanged() Build() BuildSteps() end

-- Switches for a list of spells, two columns. Returns the height used.
local function SpellSwitches(sec, y, ids, x1, x2, after)
	for i, id in ipairs(ids) do
		sec:Check(i % 2 == 1 and x1 or x2, y - math.floor((i - 1) / 2) * 24, Loop.Name(id) or ("Spell " .. id),
			Loop.Known(id) and L["In your loop."] or L["Not learned yet, used as soon as you learn it."],
			function() return Loop.On(id) end, function(v) db.spells[id] = v and true or false after() end)
	end
	return math.ceil(#ids / 2) * 24
end

local builtFor -- the build the settings window shows
local ShowSettings

local function BuildSettings()
	builtFor = ns.Talents.Spec()
	settingsWin = UI:CreateWindow({ solid = true, name = "MindlessGrindSettingsFrame", title = "Mindless Grind", addon = ADDON,
		subtitle = VERSION, width = 420, height = 400, theme = Theme(), accent = Theme().accent,
		db = db, posKey = "settingsPoint", bugUrl = BUG_URL, tabs = true, site = SITE })
	local w, c = settingsWin, ns.Class
	local X1, X2 = 16, 220
	w:Tab("loop", L["Loop"], "infinity")
	w:Tab("look", L["Look"], "palette")
	local pages = w:Tab("loop"):SubTabs({ { "setup", L["Setup"], "key" }, { "fight", L["Fight"], "sword" } })

	local sec = pages.setup:Section("key", L["How you press it"], 62, "key")
	local b = sec:Button(L["Macro for your bar"], 180, TakeMacro,
		L["Puts the macro Mindless on your cursor. Drop it on any action bar slot: that slot's key now runs the loop, no key bindings change."], "grid")
	b:SetPoint("TOPLEFT", X1, -6)
	b = sec:Button(L["Own key"], 150, CatchKey, L["Instead of the macro: a key of its own. The mouse wheel works too."], "key")
	b:SetPoint("TOPLEFT", X2, -6)
	local now = sec:Text(X1, -42, "", 380)
	now:SetJustifyH("CENTER")
	w:OnRefresh(function()
		now:SetText(KeyText() and L["Your key now: %s"]:format(KeyText()) or onBar and L["The macro is on your action bar."] or L["Not set up yet"])
	end)

	-- the build, and what goes with it
	local rows = {}
	local isRogue, isDruid = ns.class == "ROGUE", ns.class == "DRUID"
	if isDruid then rows[1] = "form" elseif c.pets then rows[1] = "pets" elseif isRogue then rows[1] = "opener" end
	sec = pages.setup:Section("build", L["Your build"], 56, "layers")
	sec:Dropdown(X1, -6, L["Play as"], 180, function()
		local t = ns.Talents
		local list = { { "auto", L["Automatic (%s)"]:format(t.Name(t.spec or c.default)) } }
		for i = 1, 3 do list[i + 1] = { i, t.Name(i) } end
		return list
	end, function() return db.spec end, function(v) db.spec = v LoopChanged() ShowSettings() end,
		L["Automatic reads your talents and follows every change: the tree with the most points decides, single talents add their spells."])
	if rows[1] == "form" then
		sec:Dropdown(X2, -6, L["Feral fights as"], 170, { { "cat", L["Cat"] }, { "bear", L["Bear"] } }, function() return db.form end,
			function(v) db.form = v LoopChanged() ShowSettings() end, L["Before you learn Cat Form it is the bear, before Bear Form your spells."])
	elseif rows[1] == "pets" then
		sec:Dropdown(X2, -6, L["Demon"], 170, function()
			local list = { { "auto", L["Automatic"] } }
			for _, id in ipairs(c.pets) do if Loop.Known(id) then list[#list + 1] = { id, Loop.Name(id) } end end
			return list
		end, function() return db.petSpell end, function(v) db.petSpell = v LoopChanged() end,
			L["Automatic: Voidwalker, without a Soul Shard the Imp."])
	elseif rows[1] == "opener" then
		sec:Dropdown(X2, -6, L["Opener"], 170, function()
			local list = { { "auto", L["Automatic"] } }
			for _, id in ipairs(c.openers) do list[#list + 1] = { id, Loop.Name(id) or tostring(id) } end
			return list
		end, function() return db.opener end, function(v) db.opener = v LoopChanged() end,
			L["Automatic: Ambush with a dagger, else Cheap Shot, else Garrote."])
	end

	-- before the fight: buffs, pet, stealth
	local ids = {}
	for _, e in ipairs(c.prep) do
		if not (e.build and e.build ~= builtFor) then ids[#ids + 1] = Loop.PrepKey(e) end
	end
	local extra = {}
	if c.pet then extra[#extra + 1] = { L["Call and send the pet"], L["Calls your pet and sends it at your target with every pull."], "pet" } end
	if isRogue then
		extra[#extra + 1] = { L["Stealth"], L["Every pull starts from Stealth."], "stealth" }
		extra[#extra + 1] = { L["Pick Pocket"], L["Picks the pockets of humanoids before the opener. Stand still for it. Turn on Auto loot below."], "pocket" }
	elseif isDruid then
		extra[#extra + 1] = { Loop.Name(c.stealth) or "Prowl", L["Cats start every pull hidden."], "prowl" }
	end
	local n = #ids + #extra
	if n > 0 then
		sec = pages.setup:Section("before", L["Before the fight"], 10 + math.ceil(n / 2) * 24, "users")
		SpellSwitches(sec, -8, ids, X1, X2, LoopChanged)
		for i, x in ipairs(extra) do
			local k = #ids + i
			sec:Check(k % 2 == 1 and X1 or X2, -8 - math.floor((k - 1) / 2) * 24, x[1], x[2], Bool(x[3], LoopChanged))
		end
	end

	sec = pages.setup:Section("after", L["After the fight"], 54, "bag")
	sec:Slider(X1, -8, L["Loot pause"], 0, 6, 0.5, function() return db.lootPause end,
		function(v) db.lootPause = v BuildSteps() end, L["For this long after a fight presses do nothing, so you can loot before the next pull."], 130,
		function(v) return ("%.1f s"):format(v) end)
	sec:Check(X2, -14, L["Auto loot"], L["The game's own setting."],
		function() return C_CVar.GetCVar("autoLootDefault") == "1" end,
		function(v) if not InCombatLockdown() then C_CVar.SetCVar("autoLootDefault", v and "1" or "0") end end)

	-- the fight: a switch per spell of the build
	ids = Loop.Switches()
	sec = pages.fight:Section("spells", L["Spells of your build"], 10 + math.ceil(#ids / 2) * 24, "sword")
	SpellSwitches(sec, -8, ids, X1, X2, LoopChanged)
	local caster = false
	local combo = false
	for _, e in ipairs(Loop.Lines()) do
		if e == "wand" then caster = true elseif type(e) == "table" and e[1] == "combo" then combo = true end
	end
	sec = pages.fight:Section("length", L["Length of your fights"], 54, "hourglass")
	sec:Check(X1, -8, L["Skip slow spells in short fights"],
		L["Damage over time and Hunter's Mark only when your enemies live long enough. Addons cannot read their health, so Mindless Grind measures how long they take to die: their health divided by your damage."],
		Bool("smart", LoopChanged))
	local len = sec:Text(X1, -34, "", 380)
	w:OnRefresh(function()
		len:SetText(L["Your fights last about %d seconds, with elites %d."]:format(Loop.Expected("normal"), Loop.Expected("elite")))
	end)
	sec = pages.fight:Section("learn", L["Learns from you"], 54, "book")
	sec:Check(X1, -8, L["Play the way I do"],
		L["Fight by hand for a while: Mindless Grind notes which attacks you use, how often and in which order, and makes your own list from it. Needs %d fights by hand in this build. Stays on your computer."]:format(ns.Learn.MIN),
		Bool("learned", function() LoopChanged() ShowSettings(true) end))
	local learned = sec:Text(X1, -34, "", 380)
	w:OnRefresh(function()
		local own, ownTime, loop, loopTime = ns.Learn.Stats()
		if own < ns.Learn.MIN then
			learned:SetText(L["Fights by hand so far: %d of %d."]:format(own, ns.Learn.MIN))
		elseif loop < ns.Learn.MIN then
			learned:SetText(L["By hand your fights last %.1f seconds."]:format(ownTime))
		else
			learned:SetText(L["By hand your fights last %.1f seconds, with the button %.1f."]:format(ownTime, loopTime))
		end
	end)
	if caster or combo then
		sec = pages.fight:Section("more", L["Details"], isRogue and 56 or 46, "sliders")
		if caster then
			sec:Check(X1, -12, L["Wand"], L["Shoots with your wand when nothing else can be cast, for example without mana."], Bool("wand", LoopChanged))
		end
		if combo then
			sec:Slider(X1, -8, L["Finisher after"], 1, 5, 1, function() return db.points end,
				function(v) db.points = v LoopChanged() end, L["Combo points before the finisher. Fewer for mobs that die fast."], 120)
		end
		if isRogue then
			sec:Dropdown(X2, -6, L["Combo points with"], 170, { { "auto", L["Automatic"] }, { "sinister", Loop.Name(1752) or "Sinister Strike" },
				{ "backstab", Loop.Name(53) or "Backstab" } }, function() return db.builder end, function(v) db.builder = v LoopChanged() end,
				L["Automatic: Mutilate with two daggers, Hemorrhage if you have it, else Sinister Strike."])
		end
	end

	w:Tab("look")
	sec = w:Section("panel", L["Panel"], 84, "layers")
	sec:Check(X1, -8, L["Show the panel"], L["Hidden, your key keeps working."],
		function() return not db.hidden end, function(v) db.hidden = not v Layout() end)
	sec:Check(X2, -8, L["Only the button"], L["Leaves out the title and the steps."], Bool("compact", Layout))
	sec:Check(X1, -32, L["Lock position"], L["The game's Edit Mode always moves it."], Bool("locked", function() end))
	sec:Slider(X2, -34, L["Scale"], 0.5, 2, 0.05, function() return db.scale end, function(v) db.scale = v Layout() end, nil, 120,
		function(v) return ("%.2f"):format(v) end)
	sec = w:Section("sound", L["Sound"], 52, "sound")
	sec:Dropdown(X1, -6, L["When a fight ends"], 200, function() return UI:SoundChoices() end,
		function() return db.readySound end, function(v) db.readySound = v UI:PlaySound(v) end,
		L["Game sounds and your own ones from SharedMedia."])
	sec = w:Section("style", L["Window"], 56, "palette")
	sec:Dropdown(X1, -6, L["Style"], 170, UI:StyleChoices(), function() return db.style or "logo" end, function(v)
		if v == (db.style or "logo") then return end
		db.style = v
		UI:AskReload()
	end, L["Applies after reloading the interface."])
	sec:Check(X2, -14, L["Minimap button"], nil, function() return not db.minimap.hide end, function(v)
		db.minimap.hide = not v
		if LDBIcon then if v then LDBIcon:Show(ADDON) else LDBIcon:Hide(ADDON) end end
	end)
	sec:WindowLook(UI:Look(db))
	w:Footer()
end

-- A window for the build played now: after a change of the build it is made again.
local function OpenSettings(again)
	if settingsWin and (again == true or builtFor ~= ns.Talents.Spec()) then
		settingsWin:Hide()
		settingsWin = nil
	end
	if not settingsWin then BuildSettings() end
	local w = settingsWin
	if w then
		w:Show()
		w:Refresh()
	end
end
ShowSettings = OpenSettings

ToggleSettings = function()
	if not panel then return end
	if settingsWin and settingsWin:IsShown() then settingsWin:Hide() else OpenSettings() end
end

function MindlessGrind_OnCompartmentClick() ToggleSettings() end

SLASH_MINDLESSGRIND1 = "/mindless"
SLASH_MINDLESSGRIND2 = "/mgrind"
SlashCmdList.MINDLESSGRIND = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if UI then UI:Trail(ADDON, "/mindless " .. msg) end
	if panel and (msg == "panel" or msg == "show" or msg == "hide") then
		if msg == "panel" then db.hidden = not db.hidden else db.hidden = msg == "hide" end
		Layout()
	elseif panel and msg == "macro" then
		TakeMacro()
	elseif panel and msg == "debug" then
		print(PREFIX .. "\n" .. Loop.fight.text)
	else
		ToggleSettings()
	end
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------

local function RegisterMinimap()
	local LDB = LibStub("LibDataBroker-1.1", true)
	LDBIcon = LibStub("LibDBIcon-1.0", true)
	if not (LDB and LDBIcon) then return end
	LDBIcon:Register(ADDON, LDB:NewDataObject(ADDON, { type = "launcher", text = "Mindless Grind",
		icon = "Interface\\AddOns\\MindlessGrind\\Icons\\minimap",
		OnClick = function(_, b)
			if b == "RightButton" then db.hidden = not db.hidden Layout() else ToggleSettings() end
		end,
		OnTooltipShow = function(tt)
			tt:AddLine("Mindless Grind")
			tt:AddLine(L["|cffffffffLeft-click:|r settings"], 0.8, 0.8, 0.8)
			tt:AddLine(L["|cffffffffRight-click:|r show or hide the panel"], 0.8, 0.8, 0.8)
		end }), db.minimap)
end

local function HookEditMode()
	UI:EditMode(panel, { addon = ADDON, label = "Mindless Grind", theme = Theme(),
		onEnter = function() editMode = true Layout() end,
		onExit = function() editMode = false Layout() end,
		onMoved = SavePosition,
		sliders = { { L["Scale"], 0.5, 2, 0.05, function() return db.scale end,
			function(v) db.scale = v Layout() end, function(v) return ("%.2f"):format(v) end } } })
end

local rebuildQueued, rebuildAfter = false, false
local function RebuildSoon(delay)
	if rebuildQueued then return end
	rebuildQueued = true
	C_Timer.After(delay, function()
		rebuildQueued = false
		if InCombatLockdown() then rebuildAfter = true return end
		Loop.Forget()
		ns.Learn.Forget()
		ns.Talents.Read()
		Build()
		BuildSteps()
		if settingsWin and settingsWin:IsShown() then ShowSettings() end
	end)
end

local scanQueued = false
local function ScanSoon()
	if scanQueued then return end
	scanQueued = true
	C_Timer.After(0.5, function()
		scanQueued = false
		ScanBars()
		if settingsWin and settingsWin:IsShown() then settingsWin:Refresh() end
	end)
end

local REBUILD = {}
events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, _, arg2, arg3)
	if event == "PLAYER_LOGIN" then
		MindlessGrindDB = MindlessGrindDB or {}
		db = MindlessGrindDB
		ns.db = db
		for k, v in pairs(DEFAULTS) do
			if db[k] == nil then db[k] = type(v) == "table" and CopyTable(v) or v end
		end
		ns.class = UnitClassBase and UnitClassBase("player") or select(2, UnitClass("player"))
		UI = LibStub("BencepoUI-1.0")
		ns.Class = ns.Classes[ns.class]
		if not ns.Class then return end
		ns.Talents.Read()
		Loop.FightText()
		Create()
		pcall(RegisterMinimap)
		pcall(HookEditMode)
		pcall(function()
			UI:Register(ADDON, { sv = db, theme = Theme, bugUrl = BUG_URL, site = SITE, whatsNew = ns.WhatsNew,
				share = { version = 1, db = function() return db end, defaults = DEFAULTS, skip = { minimap = true, fights = true, learn = true } } })
		end)
		for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED",
			"SPELLS_CHANGED", "UPDATE_MACROS", "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "UPDATE_STEALTH", "UI_ERROR_MESSAGE", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
			self:RegisterEvent(e)
		end
		-- a talent, a level or a weapon can change the build; not every client knows every event
		for _, e in ipairs({ "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "CHARACTER_POINTS_CHANGED",
			"PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED" }) do
			if pcall(self.RegisterEvent, self, e) then REBUILD[e] = true end
		end
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		self:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
		self:RegisterUnitEvent("UNIT_PET", "player")
		-- after the game used an action slot: was it our macro?
		local function used(slot) if type(slot) == "number" and IsOurs(slot) then MacroPressed() end end
		if UseAction then hooksecurefunc("UseAction", used) end
		if C_ActionBar and C_ActionBar.UseAction then hooksecurefunc(C_ActionBar, "UseAction", used) end
		self:SetScript("OnUpdate", Tick)
	elseif event == "PLAYER_REGEN_DISABLED" then
		-- the last moment before the lockdown: from here on the button runs the fight macro
		StopMoving()
		Loop.Sync(nil)
		Arm(nil)
	elseif event == "PLAYER_REGEN_ENABLED" then
		if layoutPending then Layout() end
		if buildPending then Build() end
		if rebuildAfter then rebuildAfter = false RebuildSoon(0.5) end
		Loop.CombatEnded()
		if db.readySound ~= "none" then UI:PlaySound(db.readySound) end
	elseif event == "PLAYER_TARGET_CHANGED" then
		Loop.NewTarget()
		Soon()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		Loop.Cast(arg3)
		Soon()
	elseif event == "UNIT_SPELLCAST_FAILED" then
		if shown.id and not (issecretvalue and issecretvalue(arg3)) and arg3 and Loop.Name(arg3) == Loop.Name(shown.id) then MacroPressed() end
	elseif event == "UI_ERROR_MESSAGE" then
		Loop.Error(arg2)
		Soon()
	elseif event == "UPDATE_STEALTH" then
		Soon()
	elseif event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_BINDINGS" then
		ScanSoon()
	elseif event == "UPDATE_MACROS" then
		Loop.FindMacro() -- also fires for our own edits: nothing more to do
		ScanSoon()
	elseif event == "UNIT_PET" then
		Loop.PetChanged()
	elseif event == "SPELLS_CHANGED" or REBUILD[event] then
		RebuildSoon(1)
	else
		-- the macros come from the server a moment after the login: too early would make a second one
		if event == "PLAYER_ENTERING_WORLD" then RebuildSoon(3) ScanSoon() end
		PaintSpot()
	end
end)

-- Mindless Grind
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- The secure button, the macro on the action bar and the settings. What a press does is in Loop.lua,
-- what it looks like in Symbol.lua.

local ADDON, ns = ...
local ipairs, pairs, pcall, type = ipairs, pairs, pcall, type
local InCombatLockdown = InCombatLockdown
local L, Loop, Kills, Symbol, Macros = ns.L, ns.Loop, ns.Kills, ns.Symbol, ns.Macros
-- Macros is nil after an update with /reload only: the game finds new files when it starts.

local VERSION = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version") or ""
if VERSION:find("@") then VERSION = "dev" end
local BUG_URL = "https://github.com/Bencepo/MindlessGrind/issues/new/choose"
local SITE = "https://bencepo.github.io/"
local ACCENT = { 0.96, 0.47, 0.36 } -- the coral of the logo
ns.PREFIX = "|cfff5785cMindless Grind:|r "
local PREFIX = ns.PREFIX
local BINDING = "CLICK MindlessGrindButton:LeftButton"

BINDING_HEADER_MINDLESSGRIND = "Mindless Grind"
_G["BINDING_NAME_" .. BINDING] = L["The one button"]

local DEFAULTS = {
	size = 44, alpha = 1, hidden = false, hideOnBar = false, locked = false, -- the symbol
	streaks = true, streakTime = 30, eyes = true, goals = true,
	killSound = "scale", -- rising tones, or a sound pick
	kills = { total = 0, best = 0 },
	receipt = true, vendor = true,
	readySound = "none", -- played when a fight ends
	specs = {},          -- ["Name - Realm"] = 1, 2, 3: the talent tree to play as, none: automatic
	spells = {},         -- [spellID] = false/true: the switches of spells and buffs
	points = 3,          -- builders before the finisher (rogue, cat)
	sneak = "off", -- "boxes": Stealth and Pick Pocket where junkboxes can drop, "always": with every pull (rogue)
	opener = "auto", builder = "auto", -- rogue
	prowl = false, form = "cat", -- druid
	pet = true, petSpell = "auto", -- hunter, warlock
	wand = true,         -- casters
	smart = true,        -- slow spells only when the fight lasts long enough
	learned = false,     -- play the list learned from fights by hand
	learn = {},          -- see Learn.lua
	fights = {},         -- ["Name - Realm"][kind of enemy] = seconds until it is dead
	macros = {},         -- ["Name - Realm"][key] = text: the helpful macros as they were written
	minimap = {},
}

local db, UI, T
local button, settingsWin, LDBIcon, events
local buildPending = false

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

-- At login, before a lockdown can begin: after a /reload in combat this is all the key has until the
-- fight ends. The macro keeps its text, the spells may not be loaded yet.
local function FirstArm()
	if InCombatLockdown() then return end
	if Loop.FindMacro() then
		button:SetAttribute("macro1", Loop.fight.index)
	else
		button:SetAttribute("macrotext1", Loop.fight.text)
	end
end

local function PreClick(_, mouse)
	if mouse ~= "LeftButton" then return end
	ns.Learn.Pressed()
	Symbol.Touch()
	if InCombatLockdown() then return end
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
local inReach -- it is on a bar shown now: forms and Stealth swap the main bar
local scanned = false

local actionText = C_ActionBar and C_ActionBar.GetActionText or GetActionText

local function IsOurs(slot)
	local ok, kind = pcall(GetActionInfo, slot)
	if not ok or kind ~= "macro" then return false end
	local ok2, text = pcall(actionText, slot)
	return ok2 and text == "Mindless"
end

-- The action slots of the main bar now: its page, or the one of a form or Stealth.
local function MainBar()
	local page, bonus = C_ActionBar.GetActionBarPage() or 1, C_ActionBar.GetBonusBarOffset() or 0
	if page == 1 and bonus > 0 then page = 6 + bonus end
	return (page - 1) * 12 + 1
end

local function ScanBars()
	onBar, barKey, inReach, scanned = false, nil, false, true
	if not Loop.FindMacro() then return end -- a slot can keep the name of a deleted macro
	local main, other = MainBar(), nil
	for slot = 1, 180 do
		if IsOurs(slot) then
			onBar = true
			if slot >= main and slot < main + 12 then
				inReach = true
				barKey = barKey or GetBindingKey("ACTIONBUTTON" .. (slot - main + 1))
			else
				for i, b in ipairs(BARS) do
					if i > 1 and slot >= b[1] and slot < b[1] + 12 then
						inReach = true
						barKey = barKey or GetBindingKey(b[2] .. (slot - b[1] + 1))
					end
				end
				-- another page of the main bar: its keys, once that page is shown
				if slot <= 24 or slot > 72 and slot < 145 then other = other or GetBindingKey("ACTIONBUTTON" .. ((slot - 1) % 12 + 1)) end
			end
		end
	end
	barKey = barKey or other
end

local shown = {} -- the step the macro was set to last

local function MacroPressed()
	ns.Learn.Pressed()
	Symbol.Touch()
	if not InCombatLockdown() and shown.step then Loop.Pressed(shown.step, shown.id, shown.key) end
end

local function TakeMacro()
	if InCombatLockdown() then print(PREFIX .. L["Not in combat."]) return end
	Loop.Build()
	if not Loop.fight.index and not Loop.ready then
		print(PREFIX .. L["Your macros are still loading. Try again in a moment."])
	elseif Loop.fight.index then
		PickupMacro(Loop.fight.index)
		print(PREFIX .. L["The macro is on your cursor: drop it on your action bar."])
	else
		print(PREFIX .. L["All character macro slots are taken. Delete one (/macro), then Mindless Grind can make its macro for your action bar."])
	end
end

-- What keeps the player from pressing anything; nil when all is set.
local function Missing()
	if not scanned or InCombatLockdown() or GetBindingKey(BINDING) then return nil end
	if not Loop.fight.index then return Loop.fight.told and L["No free macro slot, delete one in /macro"] or nil end -- else it is made in a moment
	if inReach then return nil end
	if GetCursorInfo() == "macro" then return L["Drop it on your action bar"] end
	return onBar and L["Not on this bar page, click for the macro"] or L["Click to get your macro"]
end

---------------------------------------------------------------------------
-- Time for a vendor: one hint for bags, gear and ammunition
---------------------------------------------------------------------------

local errandDirty, errands = true, {}

local function Errands()
	if not db.vendor then errands = {} errandDirty = true return errands end
	if not errandDirty or InCombatLockdown() then return errands end
	errandDirty, errands = false, {}
	local free, slots = 0, 0
	for bag = 0, 4 do
		local n, kind = C_Container.GetContainerNumFreeSlots(bag)
		if n and (kind or 0) == 0 then free, slots = free + n, slots + (C_Container.GetContainerNumSlots(bag) or 0) end -- not quivers and the like
	end
	if slots > 0 and free <= 2 then errands[#errands + 1] = L["Bags: %d slots free"]:format(free) end
	local worst = 1
	for slot = 1, 18 do
		local now, most = GetInventoryItemDurability(slot)
		if now and most and most > 0 then worst = math.min(worst, now / most) end
	end
	if worst <= 0.2 then errands[#errands + 1] = L["Gear: %d %% durability"]:format(math.floor(worst * 100)) end
	if ns.class == "HUNTER" and GetInventoryItemID("player", 0) then
		local ammo = GetInventoryItemCount("player", 0)
		if ammo and ammo < 200 then errands[#errands + 1] = L["Ammo: %d left"]:format(ammo) end
	end
	return errands
end

---------------------------------------------------------------------------
-- Symbol
---------------------------------------------------------------------------

local function Theme()
	return UI:ApplyStyle({ accent = { ACCENT[1], ACCENT[2], ACCENT[3], 1 } }, db.style, UI:Look(db))
end

local function KeyText()
	local key = GetBindingKey(BINDING) or barKey
	return key and (GetBindingText and GetBindingText(key, "KEY_", true) or key) or nil
end

local function FightIcon()
	local id
	if Loop.fight.index then
		local ok, v = pcall(GetMacroSpell, Loop.fight.index)
		if ok and not (issecretvalue and issecretvalue(v)) then id = v end
	end
	return id or Loop.main
end

-- The loop's clock, also while the symbol is hidden: the macro follows the step.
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
	shown.why = why
	Kills.Tick()
	Symbol.Hint(Missing())
	Symbol.Errand(Errands()[1] and L["Go see a vendor"] or nil)
	Symbol.Off(db.hidden or db.hideOnBar and inReach)
	Symbol.Tick()
	if Symbol.frame:IsShown() then
		if step == "fight" then id = FightIcon() end
		Symbol.Paint(id and C_Spell.GetSpellTexture(id), step == "idle", KeyText())
	end
	if ns.Learn.changed then
		ns.Learn.changed = false
		if settingsWin and settingsWin:IsShown() then settingsWin:Refresh() end -- counts while you watch
	end
end

local ToggleSettings

local function Tip(owner, title, ...)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:SetText(title, 1, 1, 1)
	for _, line in ipairs({ ... }) do GameTooltip:AddLine(line, 0.8, 0.8, 0.8, true) end
	GameTooltip:Show()
end

local SNEAK = { { "off", L["Off: straight into the fight"] }, { "boxes", L["For junkboxes, level 20 and up"] }, { "always", L["Before every pull"] } }

local function SetSneak(mode)
	db.sneak = mode
	if mode ~= "off" then db.sneakOn = mode end
	Build()
	if settingsWin and settingsWin:IsShown() then settingsWin:Refresh() end
end

-- A click on the symbol or /mindless stealth: off, or back to what was on before.
local function ToggleSneak()
	if ns.class ~= "ROGUE" then return end
	SetSneak(db.sneak == "off" and (db.sneakOn or "boxes") or "off")
	Symbol.Note(db.sneak == "off" and L["Stealth off"] or db.sneak == "boxes" and L["Stealth on: junkboxes"] or L["Stealth on: every pull"])
end

local HINT = {
	stealth = L["Go into Stealth"], target = L["Find a target"], pocket = L["Pick the pocket"],
	opener = L["Open the fight"], fight = L["Fight"], prep = L["Get ready"],
}

local function Create()
	T = Theme()
	ns.T = T
	-- Never seen: the key of its own clicks it. It cannot change in combat, so the symbol is a frame apart.
	button = CreateFrame("Button", "MindlessGrindButton", UIParent, "SecureActionButtonTemplate")
	button:SetSize(1, 1)
	button:SetPoint("TOPLEFT")
	button:SetAlpha(0)
	button:EnableMouse(false)
	-- acts on the down press only: one press, one action, no matter what the player's key setting is
	button:RegisterForClicks("LeftButtonDown")
	button:SetAttribute("useOnKeyDown", true)
	button:SetAttribute("type1", "macro")
	button:SetScript("PreClick", PreClick)

	Symbol.Create(T, {
		settings = function() ToggleSettings() end,
		macro = TakeMacro,
		click = ToggleSneak,
		tip = function(owner)
			local lines = { L["Build: %s"]:format(ns.Talents.Name(ns.Talents.Spec())), L["Next: %s"]:format(shown.why or HINT[shown.step] or "") }
			if Missing() then
				lines[#lines + 1] = L["Click: the macro for your action bar"]
			else
				lines[#lines + 1] = L["Press again and again: each press does the next step."]
				if ns.class == "ROGUE" then lines[#lines + 1] = L["Click: Stealth on or off"] end
			end
			lines[#lines + 1] = L["Right-click: settings and key"]
			for _, e in ipairs(errands) do lines[#lines + 1] = e end
			Tip(owner, "Mindless Grind", unpack(lines))
		end,
	})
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

local function LoopChanged() Build() end

-- Switches for a list of spells, two columns. Returns the height used.
local function SpellSwitches(sec, y, ids, x1, x2, after, packs)
	for i, id in ipairs(ids) do
		sec:Check(i % 2 == 1 and x1 or x2, y - math.floor((i - 1) / 2) * 24, Loop.Name(id) or ("Spell " .. id),
			packs and packs[id] and L["Used when your fights usually have several enemies at once."] or Loop.Known(id) and L["In your loop."] or L["Not learned yet, used as soon as you learn it."],
			function() return Loop.On(id) end, function(v) db.spells[id] = v and true or false after() end)
	end
	return math.ceil(#ids / 2) * 24
end

local builtFor, builtMacros -- the build and the macros the settings window shows
local ShowSettings

-- The helpful macros of the class: icon, name, one line, and a button that hands it over.
local function MacroPage(w)
	local groups, later = Macros.List()
	local rows, look = {}, w.T
	for n, g in ipairs(groups) do
		local sec = w:Section("macros" .. n, g[1], (#g - 2) * 36 + 8, g[2])
		for i = 3, #g do
			local m, y = g[i], -6 - (i - 3) * 36
			local icon = CreateFrame("Button", nil, sec)
			icon:SetSize(28, 28)
			icon:SetPoint("TOPLEFT", 16, y)
			local tex = icon:CreateTexture(nil, "ARTWORK")
			tex:SetAllPoints()
			tex:SetTexture(m.texture)
			UI:SkinIcon(tex, icon, look)
			icon:SetScript("OnClick", function() Macros.Take(m) w:Refresh() end)
			icon:SetScript("OnEnter", function(self) Tip(self, m.title, m.text, L["Click: put it on your cursor"]) end)
			icon:SetScript("OnLeave", GameTooltip_Hide)
			local title = sec:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			title:SetPoint("TOPLEFT", 54, y - 1)
			title:SetText(m.title)
			sec:Text(54, y - 16, m.tip, 250)
			local take = sec:Button(L["Take"], 84, function() Macros.Take(m) end, L["Makes the macro and puts it on your cursor. Drop it on any action bar slot."])
			take:SetPoint("TOPRIGHT", -16, y - 3)
			local on = sec:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			on:SetPoint("CENTER", take)
			on:SetText(L["On your bar"])
			on:SetTextColor(look.accent[1], look.accent[2], look.accent[3])
			rows[#rows + 1] = { m.name, take, on }
		end
	end
	local sec = w:Section("macrosall", L["All of them"], later > 0 and 52 or 34, "list")
	if groups[1] then
		sec:Button(L["Make all"], 110, Macros.MakeAll, L["Makes every macro of this page at once. Macros you already have stay as they are."]):SetPoint("TOPRIGHT", -16, -6)
	end
	local count = sec:Text(16, -11, "", 250)
	if later > 0 then sec:Text(16, -34, L["%d more as soon as you learn their spells."]:format(later), 380) end
	w:OnRefresh(function()
		local bars = Macros.OnBars()
		for _, r in ipairs(rows) do
			r[2]:SetShown(not bars[r[1]])
			r[3]:SetShown(bars[r[1]] or false)
		end
		count:SetText(L["Character macros in use: %d"]:format(Macros.Count()))
	end)
	return Macros.Sign()
end

local function BuildSettings()
	builtFor = ns.Talents.Spec()
	settingsWin = UI:CreateWindow({ solid = true, name = "MindlessGrindSettingsFrame", title = "Mindless Grind", addon = ADDON,
		subtitle = VERSION, width = 440, height = 400, theme = Theme(), accent = Theme().accent,
		db = db, posKey = "settingsPoint", bugUrl = BUG_URL, tabs = true, site = SITE })
	local w, c = settingsWin, ns.Class
	local X1, X2 = 26, 230
	w:Tab("loop", L["Loop"], "infinity")
	if Macros then w:Tab("macros", L["Macros"], "grid") end
	w:Tab("fun", L["Streaks"], "skull")
	w:Tab("ranks", L["Ranks"], "star")
	w:Tab("look", L["Look"], "palette")
	local pages = w:Tab("loop"):SubTabs({ { "setup", L["Setup"], "key" }, { "fight", L["Fight"], "sword" } })

	local sec = pages.setup:Section("key", L["How you press it"], 62, "key")
	local b = sec:Button(L["Macro for your bar"], 180, TakeMacro,
		L["Puts the macro Mindless on your cursor. Drop it on any action bar slot: that slot's key now runs the loop, no key bindings change."], "grid")
	b:SetPoint("TOPLEFT", X1, -6)
	b = sec:Button(L["Own key"], 150, CatchKey, L["Instead of the macro: a key of its own. The mouse wheel works too."], "key")
	b:SetPoint("TOPLEFT", X2, -6)
	local now = sec:Text(X1, -42, "", 388)
	now:SetJustifyH("CENTER")
	w:OnRefresh(function()
		now:SetText(KeyText() and L["Your key now: %s"]:format(KeyText()) or onBar and L["The macro is on your action bar."] or L["Not set up yet"])
	end)

	if SlashCmdList.BONANZAFARM then
		sec = pages.setup:Section("spots", L["Where"], 36, "map")
		b = sec:Button(L["Farm spots for your level"], 220, function() SlashCmdList.BONANZAFARM("spots") end, L["Opens the list of Bonanza."], "map")
		b:SetPoint("TOP", 0, -6)
	end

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
	end, ns.Talents.Choice, function(v) ns.Talents.Choose(v) LoopChanged() ShowSettings() end,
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
		sec = pages.setup:Section("sneak", L["Before the fight"], 54, "eye_off")
		sec:Dropdown(120, -4, L["Stealth and Pick Pocket"], 220, SNEAK, function() return db.sneak end, SetSneak,
			L["For junkboxes: only for humanoids of level 20 and up, where junkboxes can turn up. Before every pull: any humanoid's pockets. A click on the symbol or /mindless stealth switches it off and on. Turn on auto loot in the game's options."])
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

	-- the fight: a switch per spell of the build
	local packs
	ids, packs = Loop.Switches()
	sec = pages.fight:Section("spells", L["Spells of your build"], 10 + math.ceil(#ids / 2) * 24, "sword")
	SpellSwitches(sec, -8, ids, X1, X2, LoopChanged, packs)
	local caster = false
	local combo = false
	for _, e in ipairs(Loop.Lines()) do
		if e == "wand" then caster = true elseif type(e) == "table" and e[1] == "combo" then combo = true end
	end
	sec = pages.fight:Section("length", L["Your fights"], 54, "hourglass")
	sec:Check(X1, -8, L["Skip slow spells in short fights"],
		L["Damage over time and Hunter's Mark only when your enemies live long enough. Addons cannot read their health, so Mindless Grind measures how long they take to die: their health divided by your damage."],
		Bool("smart", LoopChanged))
	local len = sec:Text(X1, -34, "", 388)
	w:OnRefresh(function()
		len:SetText(L["Your fights last about %d seconds, with %.1f enemies at once."]:format(Loop.Expected("normal"), Loop.Pack()))
	end)
	sec = pages.fight:Section("learn", L["Learns from you"], 54, "book")
	sec:Check(X1, -8, L["Play the way I do"],
		L["Fight by hand for a while: Mindless Grind notes which attacks you use, how often and in which order, and makes your own list from it. Needs %d fights by hand in this build. Stays on your computer."]:format(ns.Learn.MIN),
		Bool("learned", function() LoopChanged() ShowSettings(true) end))
	local learned = sec:Text(X1, -34, "", 388)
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

	if Macros then
		w:Tab("macros")
		builtMacros = MacroPage(w)
	end

	w:Tab("fun")
	local function none() end
	sec = w:Section("streak", L["Kill streaks"], 112, "flame")
	sec:Check(X1, -8, L["Count my streaks"], L["From the second kill on, the symbol shows your streak and a ring that runs down until it ends. The ring stands still while you fight."],
		function() return db.streaks end, function(v) db.streaks = v and true or false if not v then Symbol.Streak(0) end end)
	sec:Slider(X2, -8, L["Streak ends after"], 10, 120, 5, function() return db.streakTime end, function(v) db.streakTime = v end, nil, 120,
		function(v) return v .. " s" end)
	sec:Dropdown(120, -58, L["With every kill"], 200, function() return UI:SoundChoices({ { "scale", L["Rising tones"] } }) end,
		function() return db.killSound end, function(v)
			db.killSound = v
			UI:PlaySound(v == "scale" and "file:Interface\\AddOns\\MindlessGrind\\Sounds\\k01.ogg" or v)
		end, L["Rising tones: a half step higher with every kill of a streak, one octave at most. Or a game sound, or your own ones from SharedMedia."])
	sec = w:Section("extras", L["Little things"], 82, "sparkle")
	sec:Check(X1, -8, L["Spinning eyes"], L["At 10, 25, 50 and 100 kills in a row the skull looks up."], Bool("eyes", none))
	sec:Check(X2, -8, L["Next small goal"], L["Now and then a short word beside the symbol: kills to your next level, or to your best streak."], Bool("goals", none))
	sec:Check(X1, -32, L["Vendor hint"], L["One short hint for full bags, worn gear or little ammunition, out of combat."], Bool("vendor", none))
	sec:Check(X2, -32, L["Receipt"], L["A line in the chat after every session, five minutes after the last kill. A click on it opens the receipt."], Bool("receipt", none))
	local best = sec:Text(X1, -60, "", 388)
	best:SetJustifyH("CENTER")
	w:OnRefresh(function() best:SetText(L["Your best streak: x%d. Kills in total: %d."]:format(db.kills.best, db.kills.total)) end)

	w:Tab("ranks")
	local look, art = w.T, UI:Art(ADDON)
	sec = w:Section("rank", L["Your rank"], 74, "star")
	local title = sec:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOP", 0, -6)
	title:SetTextColor(look.accent[1], look.accent[2], look.accent[3])
	local bar = CreateFrame("StatusBar", nil, sec)
	bar:SetPoint("TOP", 0, -32)
	bar:SetSize(300, 6)
	bar:SetStatusBarTexture(UI.BAR)
	bar:SetStatusBarColor(look.accent[1], look.accent[2], look.accent[3])
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(look.line[1], look.line[2], look.line[3], 0.6)
	local nextRank = sec:Text(X1, -46, "", 388)
	nextRank:SetJustifyH("CENTER")
	sec = w:Section("list", L["All ranks"], #Kills.RANKS * 20 + 8, "list")
	local lines = {}
	for i, r in ipairs(Kills.RANKS) do
		local row = { UI:ArtTex(sec, art, "skull", "ARTWORK", 14, look.accent), sec:CreateFontString(nil, "OVERLAY", "GameFontHighlight"),
			sec:CreateFontString(nil, "OVERLAY", "GameFontHighlight") }
		row[1]:ClearAllPoints()
		row[1]:SetPoint("TOPLEFT", 60, 14 - i * 20)
		row[2]:SetPoint("LEFT", row[1], "RIGHT", 8, 0)
		row[2]:SetText(r[2])
		row[3]:SetPoint("TOPRIGHT", -60, 13 - i * 20)
		row[3]:SetText(BreakUpLargeNumbers(r[1]))
		lines[i] = row
	end
	w:OnRefresh(function()
		local total = db.kills.total
		local rank = Kills.Rank(total)
		local this, after = Kills.RANKS[rank], Kills.RANKS[rank + 1]
		title:SetText(this[2])
		bar:SetMinMaxValues(0, 1)
		bar:SetValue(after and (total - this[1]) / (after[1] - this[1]) or 1)
		nextRank:SetText(after and L["%d kills in total, %d to %s"]:format(total, after[1] - total, after[2]) or L["%d kills in total. There is nothing left to learn."]:format(total))
		for i, row in ipairs(lines) do
			local color = i == rank and look.accent or i < rank and look.text or look.muted
			row[1]:SetShown(i <= rank)
			for k = 2, 3 do row[k]:SetTextColor(color[1], color[2], color[3]) end
		end
	end)

	w:Tab("look")
	sec = w:Section("symbol", L["Symbol"], 112, "circle")
	sec:Check(X1, -8, L["Show the symbol"], L["It comes when you press and fades when you stop. Hidden, your key keeps working."],
		function() return not db.hidden end, function(v) db.hidden = not v end)
	sec:Check(X2, -8, L["Lock position"], L["The game's Edit Mode always moves it."], Bool("locked", none))
	sec:Check(X1, -32, L["Hide when the macro is on my bar"], L["Streaks and goals are part of the symbol and hide with it."], Bool("hideOnBar", none))
	for i, o in ipairs({ Symbol.SizeSlider, Symbol.AlphaSlider }) do
		sec:Slider(i == 1 and X1 or X2, -62, o[1], o[2], o[3], o[4], o[5], function(v) o[6](v) Symbol.Touch() end, nil, 150, o[7])
	end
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
	sec:WindowLook(UI:Look(db), nil, true)
	w:Footer()
end

-- A window for the build played now: after a change of the build it is made again.
local function OpenSettings(again)
	if settingsWin and (again == true or builtFor ~= ns.Talents.Spec() or Macros and builtMacros ~= Macros.Sign()) then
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
	if not button then return end
	if settingsWin and settingsWin:IsShown() then settingsWin:Hide() else OpenSettings() end
end

function MindlessGrind_OnCompartmentClick() ToggleSettings() end

SLASH_MINDLESSGRIND1 = "/mindless"
SLASH_MINDLESSGRIND2 = "/mgrind"
SlashCmdList.MINDLESSGRIND = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	if UI then UI:Trail(ADDON, "/mindless " .. msg) end
	if button and (msg == "symbol" or msg == "show" or msg == "hide") then
		if msg == "symbol" then db.hidden = not db.hidden else db.hidden = msg == "hide" end
		if not db.hidden then Symbol.Touch() end
	elseif button and msg == "macro" then
		TakeMacro()
	elseif button and Macros and msg == "macros" then
		ShowSettings()
		settingsWin:SelectTab("macros")
	elseif button and msg == "stealth" then
		ToggleSneak()
	elseif button and msg == "test" then
		Kills.Test()
	elseif button and msg == "receipt" then
		Kills.Receipt()
	elseif button and msg == "debug" then
		print(PREFIX .. "\n" .. Loop.fight.text)
		print(PREFIX .. "last kill: " .. (ns.Learn.last or "none") .. "; by hand " .. ns.Learn.Stats())
		print(PREFIX .. ("kills %d (target %d, event %d, xp %d); streak x%d"):format(Kills.counted, Kills.by.target, Kills.by.party, Kills.by.xp, Kills.streak))
		print(PREFIX .. ("macro %s; on a bar %s, in reach %s, key %s; %s"):format(tostring(Loop.fight.index), tostring(onBar), tostring(inReach),
			KeyText() or "none", ns.Talents.Name(ns.Talents.Spec())))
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
			if b == "RightButton" then db.hidden = not db.hidden else ToggleSettings() end
		end,
		OnTooltipShow = function(tt)
			tt:AddLine("Mindless Grind")
			tt:AddLine(L["|cffffffffLeft-click:|r settings"], 0.8, 0.8, 0.8)
			tt:AddLine(L["|cffffffffRight-click:|r show or hide the symbol"], 0.8, 0.8, 0.8)
		end }), db.minimap)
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
		if Macros then Macros.Update() end
		ScanBars()
		if settingsWin and settingsWin:IsShown() then ShowSettings() end
	end)
end

local scanQueued = false
local function ScanSoon(delay)
	if scanQueued then return end
	scanQueued = true
	C_Timer.After(delay or 0.5, function()
		scanQueued = false
		-- deleted: make it again, as soon as the macro window is closed and the fight is over
		if Loop.ready and not Loop.FindMacro() then
			if InCombatLockdown() then
				buildPending = true
			elseif MacroFrame and MacroFrame:IsShown() then
				ScanSoon(2)
			else
				Build()
			end
		end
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
		db.stealth, db.pocket, db.pocketBoxes = nil, nil, nil -- replaced by sneak
		if db.scale then db.scale, db.point, db.compact = nil, nil, nil end -- the big panel of the first builds
		ns.db = db
		for k, v in pairs(DEFAULTS) do
			if db[k] == nil then db[k] = type(v) == "table" and CopyTable(v) or v end
		end
		ns.class = UnitClassBase and UnitClassBase("player") or select(2, UnitClass("player"))
		UI = LibStub("BencepoUI-1.0")
		ns.UI = UI
		ns.Class = ns.Classes[ns.class]
		if not ns.Class then return end
		ns.Talents.Migrate()
		ns.Talents.Read()
		Loop.fight.text = Loop.FightText()
		Create()
		FirstArm()
		Kills.Start()
		pcall(RegisterMinimap)
		pcall(function()
			UI:Register(ADDON, { sv = db, theme = Theme, bugUrl = BUG_URL, site = SITE, whatsNew = ns.WhatsNew,
				share = { version = 1, db = function() return db end, defaults = DEFAULTS, skip = { minimap = true, specs = true, fights = true, learn = true, kills = true, macros = true } } })
		end)
		for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED",
			"SPELLS_CHANGED", "UPDATE_MACROS", "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "UPDATE_STEALTH", "UI_ERROR_MESSAGE",
			"UPDATE_BONUS_ACTIONBAR", "ACTIONBAR_PAGE_CHANGED", "UPDATE_SHAPESHIFT_FORM", "BAG_UPDATE_DELAYED", "UPDATE_INVENTORY_DURABILITY", "UNIT_INVENTORY_CHANGED" }) do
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
		Loop.Sync(nil, true)
		Arm(nil)
	elseif event == "PLAYER_REGEN_ENABLED" then
		if buildPending then Build() ScanSoon() end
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
		if shown.id and not (issecretvalue and issecretvalue(arg3)) and arg3 and Loop.Name(arg3) == Loop.Name(shown.id) and not InCombatLockdown() then
			-- can be the player's own key as well: says nothing about who plays this fight
			Loop.Pressed(shown.step, shown.id, shown.key)
		end
	elseif event == "UI_ERROR_MESSAGE" then
		Loop.Error(arg2)
		Soon()
	elseif event == "UPDATE_STEALTH" then
		Soon()
	elseif event == "ACTIONBAR_SLOT_CHANGED" or event == "UPDATE_BINDINGS" then
		ScanSoon()
	elseif event == "UPDATE_BONUS_ACTIONBAR" or event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" then
		ScanSoon(0.1)
	elseif event == "BAG_UPDATE_DELAYED" then
		errandDirty = true
	elseif event == "UPDATE_INVENTORY_DURABILITY" or event == "UNIT_INVENTORY_CHANGED" then
		errandDirty = true
	elseif event == "UPDATE_MACROS" then
		Loop.FindMacro() -- also fires for our own edits: nothing more to do
		ScanSoon()
	elseif event == "UNIT_PET" then
		Loop.PetChanged()
	elseif event == "SPELLS_CHANGED" or REBUILD[event] then
		RebuildSoon(1)
	else
		-- the macros come from the server a moment after the login: too early would make a second one
		C_Timer.After(3, function() Loop.ready = true end)
		RebuildSoon(3)
		C_Timer.After(3.5, function() ScanSoon() end)
	end
end)

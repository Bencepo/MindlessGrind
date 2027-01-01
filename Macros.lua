-- Mindless Grind: helpful macros for the player's class
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Ordinary character macros, apart from the loop: the player takes them from the settings and presses
-- them like any other key. Combinations only, no plain mouseover macros. Each entry:
--   key    its name in the macro window is "MG " .. key (16 characters at most), never change it
--   id     the spell of icon and title (title = another title, icon = a picture for macros without one)
--   need   more spells that must be learned; what is not learned yet is not offered
--   tip    one short line; text: the macro
-- {1} is the name of spell 1, {1|2} the first of both that is learned, <...> is left out when a spell
-- in it is not learned. Spells by rank 1 ID.

local _, ns = ...
local L, Loop = ns.L, ns.Loop

local Macros = {}
ns.Macros = Macros

local MOST = 255
local PET = { key = "pet", title = L["Pet: attack or return"], icon = "Ability_GhoulFrenzy", tip = L["Enemy targeted: attack. Else: back to you"],
	text = "/petattack [harm,nodead]\n/petfollow [noharm][dead]" }
local WAND = { key = "wand", id = 5019, tip = L["Pressing again does not stop it"], text = "#showtooltip {5019}\n/cast !{5019}" }

local function pet(id) return setmetatable({ need = { id } }, { __index = PET }) end

local function pocket(key, id)
	return { key = key, id = id, need = { 921 }, tip = L["Pick Pocket first"], text = "#showtooltip {" .. id .. "}\n/cast [stealth] {921}\n/cast {" .. id .. "}" }
end

local LIST = {
	WARRIOR = {
		{ L["Stances"], "layers",
			{ key = "charge", id = 100, title = L["Charge or Intercept"], need = { 20252, 2457, 2458 }, tip = L["Changes the stance first, then press again"],
				text = "#showtooltip\n/cast [nocombat,nostance:1] {2457}; [nocombat] {100}; [nostance:3] {2458}; {20252}" },
			{ key = "overpower", id = 7384, need = { 2457 }, tip = L["Battle Stance first, then press again"],
				text = "#showtooltip {7384}\n/cast [nostance:1] {2457}; {7384}" },
			{ key = "taunt", id = 355, need = { 71 }, tip = L["Defensive Stance first, then press again"],
				text = "#showtooltip {355}\n/cast [nostance:2] {71}; {355}" } },
		{ L["Rage"], "flame",
			{ key = "bloodrage", id = 2687, need = { 6673 }, tip = L["Battle Shout with the new rage"], text = "#showtooltip {2687}\n/cast {2687}\n/cast {6673}" } },
	},
	PALADIN = {
		{ L["Combinations"], "sparkle",
			{ key = "judge", id = 20271, need = { 679 }, tip = L["And Holy Strike, whichever is ready"], text = "#showtooltip {20271}\n/startattack\n/cast {20271}\n/cast {679}" },
			{ key = "favor", id = 20216, need = { 635 }, tip = "{20473|635} " .. L["right after it"], text = "#showtooltip {20216}\n/cast {20216}\n/cast {20473|635}" },
			{ key = "hearth", id = 642, title = L["Bubble and Hearthstone"], tip = L["Press twice, then stand still"],
				text = "#showtooltip {642}\n/cast {642}\n/use item:6948" } },
	},
	HUNTER = {
		{ L["Pet"], "users",
			pet(883),
			{ key = "petcare", id = 136, title = L["Pet: call, revive or mend"], need = { 883, 982 }, tip = L["With Shift: revive, when its body is gone"],
				text = "#showtooltip\n/cast [@pet,dead][mod:shift] {982}; [nopet] {883}; {136}" },
			{ key = "allin", id = 19574, need = { 19577 }, tip = L["Pet attacks, with Intimidation"], text = "#showtooltip {19574}\n/petattack\n/cast {19574}\n/cast {19577}" } },
		{ L["Get away"], "move",
			{ key = "feign", id = 5384, tip = L["You and your pet stop attacking first"], text = "#showtooltip {5384}\n/stopattack\n/petfollow\n/cast {5384}" } },
	},
	ROGUE = {
		{ L["Openers"], "eye_off", pocket("ambush", 8676), pocket("cheapshot", 1833), pocket("garrote", 703), pocket("sap", 6770) },
		{ L["Handy"], "sparkle",
			{ key = "stealth", id = 1784, need = { 921 }, title = L["Stealth in the loop"], tip = L["Switches it off and on"], text = "#showtooltip {1784}\n/mindless stealth" },
			{ key = "coldblood", id = 14177, need = { 2098 }, tip = "{2098} " .. L["right after it"], text = "#showtooltip {14177}\n/cast {14177}\n/cast {2098}" } },
	},
	PRIEST = {
		{ L["Combinations"], "sparkle",
			WAND,
			{ key = "mindflay", id = 15407, tip = L["Pressing again does not cut it short"], text = "#showtooltip {15407}\n/cast [nochanneling] {15407}" },
			{ key = "scream", id = 8122, tip = L["Stops your own cast first"], text = "#showtooltip {8122}\n/stopcasting\n/cast {8122}" },
			{ key = "focus", id = 14751, need = { 2054 }, tip = "{2060|2054} " .. L["right after it"], text = "#showtooltip {14751}\n/cast {14751}\n/cast {2060|2054}" },
			{ key = "formheal", id = 2061, need = { 15473 }, tip = L["Leaves Shadowform first"], text = "#showtooltip {2061}\n/cancelaura {15473}\n/cast {2061}" } },
	},
	SHAMAN = {
		{ L["Combinations"], "sparkle",
			{ key = "totems", id = 3599, title = L["Totems"], need = { 8071 }, tip = L["One after another, press again and again"],
				text = "#showtooltip\n/castsequence reset=combat/10 {8075|8071}, {3599}<, {5675}><, {8512}>" },
			{ key = "shock", id = 8042, tip = L["Stops your own cast first"], text = "#showtooltip {8042}\n/stopcasting\n/cast {8042}" },
			{ key = "swiftness", id = 16188, need = { 331 }, tip = "{331} " .. L["right after it"], text = "#showtooltip {16188}\n/cast {16188}\n/cast {331}" },
			{ key = "mastery", id = 16166, need = { 403 }, tip = "{421|403} " .. L["right after it"], text = "#showtooltip {16166}\n/cast {16166}\n/cast {421|403}" } },
	},
	MAGE = {
		{ L["Combinations"], "sparkle",
			WAND,
			{ key = "conjure", id = 5504, title = L["Conjure water or food"], need = { 587 }, tip = L["Left-click water, right-click food"],
				text = "#showtooltip\n/cast [button:2] {587}; {5504}" },
			{ key = "counter", id = 2139, tip = L["Stops your own cast first"], text = "#showtooltip {2139}\n/stopcasting\n/cast {2139}" },
			{ key = "iceblock", id = 11958, tip = L["Stops your own cast first"], text = "#showtooltip {11958}\n/stopcasting\n/cast {11958}" },
			{ key = "presence", id = 12043, need = { 118 }, tip = "{11366|118} " .. L["right after it"], text = "#showtooltip {12043}\n/cast {12043}\n/cast {11366|118}" } },
	},
	WARLOCK = {
		{ L["Demon"], "users",
			pet(688),
			{ key = "feldom", id = 18708, need = { 697 }, tip = "{697} " .. L["right after it"], text = "#showtooltip {18708}\n/cast {18708}\n/cast {697}" } },
		{ L["Combinations"], "sparkle",
			WAND,
			{ key = "drainsoul", id = 1120, tip = L["Pressing again does not cut it short"], text = "#showtooltip {1120}\n/cast [nochanneling] {1120}" },
			{ key = "amplify", id = 18288, need = { 980 }, tip = "{980} " .. L["right after it"], text = "#showtooltip {18288}\n/cast {18288}\n/cast {980}" } },
	},
	DRUID = {
		{ L["Forms"], "layers",
			{ key = "enrage", id = 5229, need = { 5487 }, tip = L["Bear Form first, then press again"], text = "#showtooltip {5229}\n/cast [noform:1] {9634|5487}\n/cast {5229}" },
			{ key = "bearcharge", id = 16979, need = { 5487 }, tip = L["Bear Form first, then press again"], text = "#showtooltip {16979}\n/cast [noform:1] {9634|5487}\n/cast {16979}" },
			{ key = "prowl", id = 5215, need = { 768 }, tip = L["Cat Form first, then press again"], text = "#showtooltip {5215}\n/cast !{768}\n/cast !{5215}" },
			{ key = "travel", id = 783, title = L["Travel"], need = { 1066, 768 }, tip = L["Water, land or indoors: the right form"],
				text = "#showtooltip\n/cast [swimming] {1066}; [outdoors] {783}; {768}" } },
		{ L["Combinations"], "sparkle",
			{ key = "swiftness", id = 17116, need = { 5185 }, tip = L["Leaves the form, then"] .. " {5185}", text = "#showtooltip {17116}\n/cancelform\n/cast {17116}\n/cast {5185}" } },
	},
}
Macros.LIST = LIST

local function fill(text)
	local ok = true
	text = text:gsub("<(.-)>", function(part)
		for id in part:gmatch("{(%d+)}") do if not Loop.Known(tonumber(id)) then return "" end end
		return part
	end)
	text = text:gsub("{([%d|]+)}", function(ids)
		local last
		for id in ids:gmatch("%d+") do
			last = tonumber(id)
			if Loop.Known(last) then break end
		end
		local n = Loop.Name(last)
		if not n then ok = false end
		return n or ""
	end)
	return ok and text or nil
end

local function known(m)
	if m.id and not Loop.Known(m.id) then return false end
	for _, id in ipairs(m.need or {}) do if not Loop.Known(id) then return false end end
	return true
end

local function find(name)
	local first = (MAX_ACCOUNT_MACROS or 120) + 1
	local _, count = GetNumMacros()
	for i = first, first + (count or 0) - 1 do
		local n, _, body = GetMacroInfo(i)
		if n == name then return i, body end
	end
end

-- What the addon wrote, per character: a macro the player has edited since is never touched again.
local function written()
	local who = UnitName("player") .. " - " .. GetRealmName()
	ns.db.macros[who] = ns.db.macros[who] or {}
	return ns.db.macros[who]
end

-- The macros that can be made now: { { title, icon, { key, name, title, tip, text, texture }, ... }, ... },
-- and how many more come with spells not learned yet.
function Macros.List()
	local groups, later = {}, 0
	for _, g in ipairs(LIST[ns.class] or {}) do
		local group = { g[1], g[2] }
		for i = 3, #g do
			local m = g[i]
			local text = known(m) and fill(m.text)
			if text and #text <= MOST then
				group[#group + 1] = { key = m.key, name = "MG " .. m.key, icon = m.icon, text = text, tip = fill(m.tip) or "",
					title = m.title or Loop.Name(m.id), texture = m.icon and "Interface\\Icons\\" .. m.icon or C_Spell.GetSpellTexture(m.id) }
			else
				later = later + 1
			end
		end
		if group[3] then groups[#groups + 1] = group end
	end
	return groups, later
end

-- Which macros can be made, as one word: when it changes, the settings page is out of date.
function Macros.Sign()
	local s = {}
	for _, g in ipairs(Macros.List()) do for i = 3, #g do s[#s + 1] = g[i].key end end
	return table.concat(s, " ")
end

-- Makes the macro if it is not there. Returns its place, or nil when no slot is free.
local function make(m)
	local index = find(m.name)
	if index then return index end
	pcall(CreateMacro, m.name, m.icon or "INV_MISC_QUESTIONMARK", m.text, true)
	index = find(m.name)
	if index then written()[m.key] = m.text end
	return index
end

-- Why nothing can be made or taken now.
local function blocked()
	if InCombatLockdown() then return L["Not in combat."] end
	if MacroFrame and MacroFrame:IsShown() then return L["Close the macro window first."] end
end

local FULL = L["All character macro slots are taken. Delete one in /macro first."]

-- Makes it if needed and puts it on the cursor.
function Macros.Take(m)
	local why = blocked()
	local index = not why and make(m)
	if index then PickupMacro(index) end
	print(ns.PREFIX .. (why or index and L["%s is on your cursor: drop it on your action bar."]:format(m.title) or FULL))
end

function Macros.MakeAll()
	local why = blocked()
	if why then print(ns.PREFIX .. why) return end
	local made = 0
	for _, g in ipairs(Macros.List()) do
		for i = 3, #g do
			local there = find(g[i].name)
			if not there and not make(g[i]) then print(ns.PREFIX .. FULL) return end
			if not there then made = made + 1 end
		end
	end
	print(ns.PREFIX .. L["%d macros made. Take them from the list or from /macro."]:format(made))
end

-- A new spell can change a macro (a better totem): only those the player has left as they were.
function Macros.Update()
	if blocked() then return end
	local mine = written()
	for _, g in ipairs(Macros.List()) do
		for i = 3, #g do
			local m = g[i]
			if mine[m.key] and mine[m.key] ~= m.text then
				local index, body = find(m.name)
				if index and body == mine[m.key] then
					pcall(EditMacro, index, m.name, nil, m.text)
					mine[m.key] = m.text
				end
			end
		end
	end
end

-- { [name of a macro] = true }: those on an action bar that still exist.
function Macros.OnBars()
	local actionText = C_ActionBar and C_ActionBar.GetActionText or GetActionText
	local on = {}
	for slot = 1, 180 do
		local ok, kind = pcall(GetActionInfo, slot)
		if ok and kind == "macro" then
			local ok2, name = pcall(actionText, slot)
			if ok2 and type(name) == "string" and name:find("^MG ") and find(name) then on[name] = true end
		end
	end
	return on
end

function Macros.Count()
	local _, count = GetNumMacros()
	return count or 0
end

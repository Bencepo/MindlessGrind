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
local WAND = { key = "wand", id = 5019, tip = L["Pressing again does not stop it"], text = "#showtooltip {5019}\n/cast !{5019}" }

local function pet(id)
	return { key = "pet", title = L["Pet: attack or return"], icon = "Ability_GhoulFrenzy", need = { id },
		tip = L["Enemy targeted: attack. Else: back to you"], text = "/petattack [harm,nodead]\n/petfollow [noharm][dead]" }
end

local function pocket(key, id)
	return { key = key, id = id, need = { 921 }, tip = L["Pick Pocket first"], text = "#showtooltip {" .. id .. "}\n/cast [stealth] {921}\n/cast {" .. id .. "}" }
end

-- One spell and the next with it; better: a stronger one in its place once it is learned.
local function after(key, id, nextID, better)
	local spell = "{" .. (better and better .. "|" or "") .. nextID .. "}"
	return { key = key, id = id, need = { nextID }, tip = spell .. " " .. L["right after it"],
		text = "#showtooltip {" .. id .. "}\n/cast {" .. id .. "}\n/cast " .. spell }
end

local function interrupt(key, id)
	return { key = key, id = id, tip = L["Stops your own cast first"], text = "#showtooltip {" .. id .. "}\n/stopcasting\n/cast {" .. id .. "}" }
end

local function channel(key, id)
	return { key = key, id = id, tip = L["Pressing again does not cut it short"], text = "#showtooltip {" .. id .. "}\n/cast [nochanneling] {" .. id .. "}" }
end

local function bear(key, id)
	return { key = key, id = id, need = { 5487 }, tip = L["Bear Form first, then press again"],
		text = "#showtooltip {" .. id .. "}\n/cast [noform:1] {9634|5487}\n/cast {" .. id .. "}" }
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
			after("favor", 20216, 635, 20473),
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
			after("coldblood", 14177, 2098) },
	},
	PRIEST = {
		{ L["Combinations"], "sparkle",
			WAND,
			channel("mindflay", 15407),
			interrupt("scream", 8122),
			after("focus", 14751, 2054, 2060),
			{ key = "formheal", id = 2061, need = { 15473 }, tip = L["Leaves Shadowform first"], text = "#showtooltip {2061}\n/cancelaura {15473}\n/cast {2061}" } },
	},
	SHAMAN = {
		{ L["Combinations"], "sparkle",
			{ key = "totems", id = 3599, title = L["Totems"], need = { 8071 }, tip = L["One after another, press again and again"],
				text = "#showtooltip\n/castsequence reset=combat/10 {8075|8071}, {3599}<, {5675}><, {8512}>" },
			interrupt("shock", 8042),
			after("swiftness", 16188, 331),
			after("mastery", 16166, 403, 421) },
	},
	MAGE = {
		{ L["Combinations"], "sparkle",
			WAND,
			{ key = "conjure", id = 5504, title = L["Conjure water or food"], need = { 587 }, tip = L["Left-click water, right-click food"],
				text = "#showtooltip\n/cast [button:2] {587}; {5504}" },
			interrupt("counter", 2139),
			interrupt("iceblock", 11958),
			after("presence", 12043, 118, 11366) },
	},
	WARLOCK = {
		{ L["Demon"], "users",
			pet(688),
			after("feldom", 18708, 697) },
		{ L["Combinations"], "sparkle",
			WAND,
			channel("drainsoul", 1120),
			after("amplify", 18288, 980) },
	},
	DRUID = {
		{ L["Forms"], "layers",
			bear("enrage", 5229),
			bear("bearcharge", 16979),
			{ key = "prowl", id = 5215, need = { 768 }, tip = L["Cat Form first, then press again"], text = "#showtooltip {5215}\n/cast !{768}\n/cast !{5215}" },
			{ key = "travel", id = 783, title = L["Travel"], need = { 1066, 768 }, tip = L["Water, land or indoors: the right form"],
				text = "#showtooltip\n/cast [swimming] {1066}; [outdoors] {783}; {768}" } },
		{ L["Combinations"], "sparkle",
			{ key = "swiftness", id = 17116, need = { 5185 }, tip = L["Leaves the form, then"] .. " {5185}", text = "#showtooltip {17116}\n/cancelform\n/cast {17116}\n/cast {5185}" } },
	},
}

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

local function learned(m)
	if m.id and not Loop.Known(m.id) then return false end
	for _, id in ipairs(m.need or {}) do if not Loop.Known(id) then return false end end
	return true
end

local find = Loop.MacroAt

-- What the addon wrote, per character: a macro the player has edited since is never touched again.
local function written()
	local who = ns.Me()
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
			local text = learned(m) and fill(m.text)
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

-- The macros that can be made, as one text: when it changes, the settings page is out of date.
function Macros.Sign()
	local s = {}
	for _, g in ipairs(Macros.List()) do for i = 3, #g do s[#s + 1] = g[i].text end end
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
	if not next(mine) then return end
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
	local on = {}
	for slot = 1, 180 do
		local name = Loop.MacroOn(slot)
		if name and name:find("^MG ") and find(name) then on[name] = true end
	end
	return on
end

function Macros.Count()
	local _, count = GetNumMacros()
	return count or 0
end

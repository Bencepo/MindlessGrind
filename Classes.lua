-- Mindless Grind: what each class and build does
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Per class: trees (names, anchors: talents that tell which tree is which), prep (kept up before a
-- fight), and per tree a list of macro lines, most important first. All spells by their rank 1 ID;
-- what is not learned or switched off is left out. Kinds of lines:
--   target, stop (never cut a channel), attack, pet, auto (Auto Shot), wand
--   { "open", id }      only as the pull, out of combat (far = true: not when the target is close already)
--   { "aoe", id, pack = n }  when about n enemies or more fight you at once (Loop.Pack)
--   { "cast", id }      whenever it is ready
--   { "once", id, ... } once per target, in this order
--   { "round", id, ... } in this order, again and again (switch = true: its spells get a switch)
--   { "combo", first = { ids }, builder = fn, finisher = fn }  builders, then the finisher
--                       (lead = true: first needs a combo point, double = id: this builder gives two)
-- Fields: unless = { ids } (left out when one of them is known), talent = id (only with the talent),
-- when = fn, keep = true (the last to go when the macro gets longer than 255 characters).
-- Per class also off = { [id] = true }: off until the player switches them on, they pull more mobs, cost
-- much mana or need longer fights; openerNeeds = { [id] = fn }: when an opener can be used.
-- Priorities follow the Wowhead and Icy Veins leveling guides for WoW Forever (Jan 2027), without the steps that need
-- health, rage, energy or buffs in combat: the game does not let addons read those.
-- Heals, Mend Pet and shields are left out on purpose: they stay the player's own (Ben, Dec 2026).

local _, ns = ...

local function known(id) return ns.Loop.Known(id) end
local function has(id) return ns.Talents.Has(id) end

local function firstKnown(...)
	for i = 1, select("#", ...) do
		local id = select(i, ...)
		if known(id) then return id end
	end
end

local C = {}
ns.Classes = C

---------------------------------------------------------------------------
C.WARRIOR = {
	trees = { "Arms", "Fury", "Protection" }, default = 1,
	anchors = { { 12282, 16462, 12294, 12292, 1310222 }, { 12321, 12320, 23881, 12328, 1329555 }, { 12301, 12298, 23922, 12975, 12809 } },
	prep = { { 6673, rage = true } }, -- Battle Shout: only with the rage left from the last fight, else straight to Charge
	builds = {
		{ "target", "attack", { "open", 100 }, { "once", 772 }, { "cast", 402927 }, { "aoe", 12292, pack = 2 },
			{ "cast", 1310222 }, { "cast", 12294 }, { "aoe", 6343, pack = 2 }, { "cast", 7384 }, { "aoe", 845, pack = 2 }, { "cast", 5308 },
			{ "cast", 1240193, talent = 12862 }, { "cast", 78, unless = { 12294, 1310222 }, keep = true } },
		{ "target", "attack", { "open", 100 }, { "once", 772 }, { "cast", 402927 }, { "cast", 1680 }, { "cast", 23881 }, { "aoe", 845, pack = 2 },
			{ "cast", 7384, unless = { 1680 } }, { "cast", 1329555 }, { "cast", 5308 }, { "cast", 78, unless = { 23881, 1329555 }, keep = true } },
		{ "target", "attack", { "open", 100 }, { "once", 772 }, { "cast", 2565 }, { "aoe", 6343, pack = 2 }, { "cast", 6572 }, { "cast", 23922 }, { "cast", 402927 },
			{ "aoe", 845, pack = 2 }, { "cast", 6343 }, { "cast", 7386, keep = true }, { "cast", 78, unless = { 7386 }, keep = true } },
	},
}

---------------------------------------------------------------------------
local function seal()
	if ns.Talents.Spec() == 2 and known(1311649) then return 1311649 end
	return firstKnown(20375, 20154, 21084)
end
C.PALADIN = {
	trees = { "Holy", "Protection", "Retribution" }, default = 3,
	anchors = { { 20205, 20262, 20216, 5923 }, { 20257, 20127, 20925, 20177, 20143 }, { 20060, 20101, 20375, 20066, 1310735 } },
	prep = {
		{ 7294, 465, group = { 7294, 465, 19746, 19876, 19888, 19891 } },
		{ 19740, group = { 19740, 19742, 20217, 1038, 20911 } },
		{ pick = seal, key = 20154, group = { 20375, 20154, 21084, 21082, 20164, 20165, 20166, 1311649 } },
	},
	builds = {
		{ "target", "attack", { "cast", 24275 }, { "cast", 20473 }, { "cast", 20271 }, { "cast", 679 }, { "cast", 879 }, { "aoe", 26573, pack = 2 }, { "once", pick = seal, key = 20154 } },
		{ "target", "attack", { "cast", 20925 }, { "aoe", 26573, pack = 2 }, { "cast", 20271 }, { "cast", 679 }, { "cast", 24275 }, { "cast", 879 }, { "once", pick = seal, key = 20154 } },
		{ "target", "attack", { "cast", 24275 }, { "cast", 679 }, { "cast", 20271 }, { "cast", 879 }, { "aoe", 26573, pack = 2 }, { "once", pick = seal, key = 20154 } },
	},
}

---------------------------------------------------------------------------
local RANGED = { "target", "pet", "auto", { "once", 1130, 1978 },
	-- up close first: at range the game skips them, up close it skips the shots
	{ "cast", 1495 }, { "cast", 2973 }, { "aoe", 2643, pack = 2 }, { "cast", 1293527 }, { "cast", 3044 } }
-- Aimed Shot shares its cooldown with Multi-Shot: packs get the Multi-Shot
local MARKSMAN = { "target", "pet", "auto", { "once", 1130, 1978 },
	{ "cast", 1495 }, { "cast", 2973 }, { "aoe", 2643, pack = 2 }, { "cast", 19434 }, { "cast", 3044 }, { "cast", 1293527 } }
C.HUNTER = {
	trees = { "Beast Mastery", "Marksmanship", "Survival" }, default = 1, pet = { 883 }, revive = 982, loneWolf = 415370, off = { [19306] = true },
	anchors = { { 19552, 19583, 19577, 19574, 1293241 }, { 19498, 19407, 19416, 19461, 19503 }, { 24293, 19295, 19263, 19306, 1317257 } },
	prep = { { 13165, group = { 13163, 13165, 13161, 5118, 13159, 20043 } } },
	builds = {
		RANGED, MARKSMAN,
		-- from Strider Kick on Survival fights up close, the shots only pull
		function()
			if not known(1317257) then return RANGED end
			return { "target", "pet", { "open", 1978, far = true }, "attack", { "once", 1130 }, { "cast", 1495 }, { "cast", 2973 }, { "cast", 1317257 },
				{ "cast", 19306 }, { "cast", 1293527 }, { "cast", 3044 } }
		end,
	},
}

---------------------------------------------------------------------------
local function dagger(slot) return ns.Loop.Dagger(slot) end
local function rogueBuilder()
	local want = ns.db.builder
	if want == "backstab" and known(53) and dagger(16) then return 53 end
	if want == "sinister" then return 1752 end
	if known(1310706) and dagger(16) and dagger(17) then return 1310706 end
	if known(16511) then return 16511 end
	return 1752
end
-- Shank gives energy back and has a cooldown, so it comes before the combo line, which is ready all the time.
local function rogue(finisher, ...)
	local list = { "target", "attack", ... } ---@type any[]
	list[#list + 1] = { "cast", 1329283 }
	list[#list + 1] = { "combo", first = { 5171 }, lead = true, double = 1310706, builder = rogueBuilder, finisher = finisher }
	list[#list + 1] = { "cast", 1752, keep = true }
	return list
end
local function eviscerate() return 2098 end
-- Death Mark is the finisher of Subtlety; with a cooldown of its own it would hold up the sequence
local function deathMark() return known(1316709) and ns.Loop.Cooldown(1316709) <= 1.5 and 1316709 or 2098 end
C.ROGUE = {
	trees = { "Assassination", "Combat", "Subtlety" }, default = 2, stealth = 1784, pocket = 921, off = { [5171] = true },
	anchors = { { 13741, 14144, 14138, 14128, 14177 }, { 13732, 13712, 14251, 13877, 13750 }, { 13983, 13958, 14185, 16511, 1316709 } },
	openers = { 8676, 1833, 703 }, openerNeeds = { [8676] = function() return dagger(16) end },
	builders = { 1752, 53, 16511, 1310706 }, prep = {},
	openerOf = { 703, 1833, 703 }, -- the first choice of each tree
	builds = { rogue(eviscerate), rogue(eviscerate, { "cast", 14251 }, { "aoe", 13877, pack = 2 }), rogue(deathMark, { "cast", 14278 }) },
}

---------------------------------------------------------------------------
local function noWand() return not ns.Loop.Wands() end
local HOLY = { "stop", "target", { "open", 14914 }, { "once", 589 }, { "cast", 8092 }, { "cast", 585 }, "wand" }
C.PRIEST = {
	trees = { "Discipline", "Holy", "Shadow" }, default = 3,
	anchors = { { 14524, 14523, 14531, 14751, 10060 }, { 14913, 14908, 14889, 20711, 14901 }, { 15260, 15270, 15407, 15487, 15473 } },
	prep = { { 1243, group = { 1243, 21562 } }, { 588 }, { 15473, build = 3 } },
	builds = {
		-- Discipline: Penance hurts enemies, the wand does the rest
		{ "stop", "target", { "open", 14914 }, { "open", 585 }, { "cast", 402174 }, { "cast", 8092 }, { "once", 589 }, { "cast", 585, when = noWand }, "wand" },
		HOLY,
		{ "stop", "target", { "open", 8092 }, { "once", 589, 2944 }, { "cast", 8092 }, { "cast", 15407 }, { "cast", 585, unless = { 15407 } }, "wand" },
	},
}

---------------------------------------------------------------------------
local CASTING = { "target", { "once", 8050 }, { "aoe", 421, pack = 2 }, { "cast", 403 } }
C.SHAMAN = {
	trees = { "Elemental", "Enhancement", "Restoration" }, default = 2,
	anchors = { { 16039, 16035, 16164, 16089, 16166 }, { 16043, 16255, 16266, 17364, 16268 }, { 16182, 16179, 16188, 16190, 16178 } },
	prep = {
		{ 324, group = { 324, 408510 } },
		{ kind = "imbue", key = 8017, pick = function()
			if ns.Talents.Spec() == 2 then return firstKnown(8232, 8017, 8024) end
			return firstKnown(8024, 8017)
		end },
	},
	builds = {
		CASTING,
		{ "target", { "open", 403, far = true }, "attack", { "cast", 17364 }, { "cast", 8042 }, { "once", 324 } },
		CASTING,
	},
}

---------------------------------------------------------------------------
C.MAGE = {
	trees = { "Arcane", "Fire", "Frost" }, default = 3,
	anchors = { { 11237, 28574, 11210, 12043, 12042 }, { 11069, 11119, 11366, 11115, 11129 }, { 11189, 11070, 11071, 11170, 11426 } },
	prep = {
		{ 1459, group = { 1459, 23028 } },
		{ key = 168, group = { 168, 7302, 6117 }, pick = function()
			if ns.Talents.Spec() == 3 then return firstKnown(7302, 168) end
			return firstKnown(6117, 7302, 168)
		end },
	},
	builds = {
		-- Arcane Blast has no cooldown: a few of them, then Arcane Missiles, which ends the stacks
		{ "stop", "target", { "open", 116 }, { "aoe", 1449, pack = 3 }, { "aoe", 120, pack = 2 }, { "cast", 1326079 }, { "cast", 2136 }, { "round", 400574, 400574, 5143, switch = true },
			{ "cast", 116, unless = { 400574, 5143 } }, { "cast", 133, unless = { 400574, 5143, 116 } }, "wand" },
		{ "stop", "target", { "open", 401502 }, { "open", 11366 }, { "open", 133 }, { "aoe", 1449, pack = 3 }, { "aoe", 120, pack = 2 }, { "cast", 2136 },
			{ "cast", 2948 }, { "cast", 133, unless = { 2948 } }, "wand" },
		{ "stop", "target", { "open", 116 }, { "aoe", 1449, pack = 3 }, { "aoe", 120, pack = 2 }, { "cast", 2136 }, { "cast", 116 }, { "cast", 133, unless = { 116 } }, "wand" },
	},
}

---------------------------------------------------------------------------
local function drains() return UnitLevel("player") >= 30 or noWand() end
C.WARLOCK = {
	trees = { "Affliction", "Demonology", "Destruction" }, default = 1, pet = { 697, 688 }, pets = { 697, 688, 712, 713, 691 },
	anchors = { { 18182, 17810, 18094, 18223, 18265 }, { 18703, 18694, 18697, 18788, 19028 }, { 17917, 17793, 17788, 17962, 17959 } },
	prep = { { 706, 687, group = { 687, 706 } } },
	builds = {
		{ "stop", "target", "pet", { "once", 172, 980, 18265 }, { "cast", 689, when = drains }, { "cast", 686, when = noWand }, "wand" },
		{ "stop", "target", "pet", { "once", 172, 348, 980 }, { "cast", 686 }, "wand" },
		function()
			local On = ns.Loop.On
			if known(17962) and On(17962) and On(348) then
				-- Conflagrate uses up Immolate, so it comes when Immolate has done its work
				local nuke = known(412758) and On(412758) and 412758 or 686
				return { "stop", "target", "pet", { "open", 686 }, { "once", 980 }, { "round", 348, nuke, nuke, nuke, 17962, switch = true },
					{ "cast", 412758 }, { "cast", 686, unless = { 412758 } }, "wand" }
			end
			return { "stop", "target", "pet", { "open", 686 }, { "once", 348, 172, 980 }, { "cast", 17962 }, { "cast", 412758 }, { "cast", 686, unless = { 412758 } }, "wand" }
		end,
	},
}

---------------------------------------------------------------------------
-- Feral: cat, before Cat Form (level 20) bear, before Bear Form (level 10) caster.
local function feralForm()
	if ns.Talents.Spec() ~= 2 then return ns.Talents.Spec() == 1 and known(24858) and 24858 or nil end
	if ns.db.form == "bear" and known(5487) then return firstKnown(9634, 5487) end
	return firstKnown(768, 5487)
end
local CASTER = { "stop", "target", { "open", 5176 }, { "once", 8921, 5570 }, { "cast", 5176 } }
C.DRUID = {
	trees = { "Balance", "Feral Combat", "Restoration" }, default = 2, form = feralForm, stealth = 5215, stealthForm = 768,
	anchors = { { 16814, 16845, 16880, 5570, 24858 }, { 16934, 16947, 16940, 16972, 17007 }, { 17063, 17069, 17104, 17116, 18562 } },
	openers = { 9005 }, builders = { 1082, 5221 },
	prep = { { 1126, group = { 1126, 21849 }, human = true }, { 467, human = true } },
	builds = {
		function()
			if not has(408248) then return CASTER end
			-- Eclipse: Wrath builds it, Starfire spends it
			return { "stop", "target", { "open", 5176 }, { "once", 5570, 8921 }, { "round", 5176, 5176, 2912, 2912 }, { "cast", 5176 } }
		end,
		function()
			local f = feralForm()
			if f == 768 then
				return { "target", "attack", { "form", 768 }, { "combo", first = { 1822 }, builder = function() return 1082 end,
					finisher = function()
						-- Rip needs a long fight, unless the talent makes Ferocious Bite the better one anyway
						if known(1079) and not has(1328613) and ns.Loop.Expected() >= 18 then return 1079 end
						return firstKnown(22568, 1079)
					end }, { "cast", 1322605 }, { "cast", 1082, keep = true } }
			elseif f then
				return { "target", "attack", { "form", f }, { "cast", 407995 }, { "aoe", 779, pack = 2 }, { "cast", 1328616 }, { "cast", 779, unless = { 1328616 } }, { "cast", 6807, keep = true } }
			end
			return CASTER
		end,
		CASTER,
	},
}

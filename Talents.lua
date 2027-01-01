-- Mindless Grind: which build is played
-- Copyright (c) 2026 Bencepo. All rights reserved.
--
-- Reads the talent trees through C_Traits (WoW Forever keeps all three trees of a class in one trait
-- tree). A tree is found by its anchor talents (Classes.lua), so no node IDs are needed. Talents are
-- identified by spell ID. Out of combat only; without readable talents the class default is used.

local _, ns = ...
local ipairs, pairs, pcall, type = ipairs, pairs, pcall, type

local Talents = { points = { 0, 0, 0 }, ranks = {}, names = {}, spec = nil }
ns.Talents = Talents

local issecret = issecretvalue or function() return false end
ns.issecret = issecret

-- The character, as the key of everything saved per character.
function ns.Me() return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?") end

-- The value of a game function, or nil when it fails or the game hides the value.
local function read(fn, ...)
	if not fn then return nil end
	local ok, a, b = pcall(fn, ...)
	if not ok or issecret(a) then return nil end
	if issecret(b) then b = nil end
	return a, b
end
ns.read = read

local function configID()
	local id = C_ClassTalents and read(C_ClassTalents.GetActiveConfigID)
	if id then return id end
	local si = C_SpecializationInfo
	if si and si.GetCombatConfigIDForSpecGroup then
		return read(si.GetCombatConfigIDForSpecGroup, read(si.GetActiveSpecGroup) or 1)
	end
end

local function rankOf(node)
	local r = 0
	for _, k in ipairs({ "activeRank", "currentRank", "ranksPurchased" }) do
		local v = node[k]
		if type(v) == "number" and not issecret(v) and v > r then r = v end
	end
	return r
end

-- Reads everything again. True when the build (tree or a talent) changed.
function Talents.Read()
	local id = C_Traits and configID()
	local config = id and read(C_Traits.GetConfigInfo, id)
	if type(config) ~= "table" or type(config.treeIDs) ~= "table" then return false end
	local anchor = {}
	for tree, list in ipairs(ns.Class.anchors) do
		for _, spell in ipairs(list) do anchor[spell] = tree end
	end
	local ranks, nodes, treeOfGroup, nameOfGroup = {}, {}, {}, {}
	for _, treeID in ipairs(config.treeIDs) do
		for _, g in ipairs(read(C_Traits.GetGroupDisplayInfoByTreeID, treeID) or {}) do nameOfGroup[g.groupID] = g.displayName or "" end
		for _, nodeID in ipairs(read(C_Traits.GetTreeNodes, treeID) or {}) do
			local node = read(C_Traits.GetNodeInfo, id, nodeID)
			if type(node) == "table" and node.entryIDs then
				local rank, tree = rankOf(node), nil
				for _, entryID in ipairs(node.entryIDs) do
					local entry = read(C_Traits.GetEntryInfo, id, entryID)
					local def = entry and entry.definitionID and read(C_Traits.GetDefinitionInfo, entry.definitionID)
					if def and def.spellID then
						ranks[def.spellID] = rank
						tree = tree or anchor[def.spellID]
					end
				end
				nodes[#nodes + 1] = { node = node, rank = rank, tree = tree }
				if tree then
					for _, g in ipairs(node.groupIDs or {}) do
						if nameOfGroup[g] then treeOfGroup[g] = tree end
					end
				end
			end
		end
	end
	if #nodes == 0 then return false end
	local points = { 0, 0, 0 }
	for _, n in ipairs(nodes) do
		local tree = n.tree
		for _, g in ipairs(n.node.groupIDs or {}) do tree = tree or treeOfGroup[g] end
		if not tree then
			-- no display groups: the tree of the anchor talent nearest on the page
			local best
			for _, a in ipairs(nodes) do
				if a.tree and type(a.node.posX) == "number" and type(n.node.posX) == "number" then
					local d = math.abs(a.node.posX - n.node.posX)
					if not best or d < best then best, tree = d, a.tree end
				end
			end
		end
		if tree then points[tree] = points[tree] + n.rank end
	end
	for g, tree in pairs(treeOfGroup) do Talents.names[tree] = nameOfGroup[g] end
	local spec, most = nil, 0
	for tree = 1, 3 do
		if points[tree] > most then spec, most = tree, points[tree] end
	end
	local changed = spec ~= Talents.spec
	for spell, rank in pairs(ranks) do
		if (Talents.ranks[spell] or 0) ~= rank then changed = true end
	end
	Talents.points, Talents.ranks, Talents.spec = points, ranks, spec
	return changed
end

function Talents.Has(spell) return (Talents.ranks[spell] or 0) > 0 end

function Talents.Name(tree)
	local n = Talents.names[tree]
	return n and n ~= "" and n or ns.Class.trees[tree]
end

-- The player's own choice, per character: 1, 2, 3 or "auto".
function Talents.Choice() return ns.db.specs[ns.Me()] or "auto" end
function Talents.Choose(v) ns.db.specs[ns.Me()] = type(v) == "number" and v or nil end

-- Up to 0.2.0 one choice counted for every character. It moves over only when no other character has
-- played with the addon; else nobody knows whose it was.
function Talents.Migrate()
	local db, me = ns.db, ns.Me()
	local old = db.spec
	db.spec = nil
	if type(old) ~= "number" then return end
	for who in pairs(db.fights) do
		if who ~= me then return end
	end
	db.specs[me] = old
end

-- The build in use: the player's own choice, else the tree with the most points, else the default.
function Talents.Spec()
	local want = Talents.Choice()
	if type(want) == "number" then return want end
	return Talents.spec or ns.Class.default
end

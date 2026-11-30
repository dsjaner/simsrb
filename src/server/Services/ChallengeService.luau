--[[
	ChallengeService — "Hamon ng Buhay", the adulting challenges.

	Other services report what happened:
	  ChallengeService.record(player, "shift")          -- adds 1 (or `amount`)
	  ChallengeService.setAtLeast(player, "savings", n) -- progress = max(progress, n)
	Every challenge listening to that event moves forward. Finishing one pays its
	reward and may unlock a perk (Config.Perks), which other services read as
	the player attribute Perk_<id>.

	Replicated state: Ch_<event> (progress number per event), ChDone_<id> (true).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Remotes = require(script.Parent.Remotes)

local ChallengeService = {}

local function checkDone(player: Player, event: string)
	local progress = player:GetAttribute("Ch_" .. event) or 0
	for _, id in Config.ChallengeOrder do
		local ch = Config.Challenges[id]
		if ch.event == event and progress >= ch.goal and not player:GetAttribute("ChDone_" .. id) then
			player:SetAttribute("ChDone_" .. id, true)
			local parts = { string.format("🏆 Hamon natapos: %s %s!", ch.icon, ch.title) }
			if ch.reward > 0 then
				player:SetAttribute("Pesos", (player:GetAttribute("Pesos") or 0) + ch.reward)
				table.insert(parts, "+" .. Util.formatPesos(ch.reward))
			end
			if ch.perk then
				local perk = Config.Perks[ch.perk]
				player:SetAttribute("Perk_" .. ch.perk, true)
				table.insert(parts, string.format("Bagong perk: %s %s (%s)", perk.icon, perk.label, perk.desc))
			end
			Remotes.notify(player, table.concat(parts, "  "), "good")
		end
	end
end

function ChallengeService.record(player: Player, event: string, amount: number?)
	local key = "Ch_" .. event
	player:SetAttribute(key, (player:GetAttribute(key) or 0) + (amount or 1))
	checkDone(player, event)
end

function ChallengeService.setAtLeast(player: Player, event: string, value: number)
	local key = "Ch_" .. event
	if value > (player:GetAttribute(key) or 0) then
		player:SetAttribute(key, value)
		checkDone(player, event)
	end
end

-- Overwrites progress (used for streaks that can break).
function ChallengeService.set(player: Player, event: string, value: number)
	player:SetAttribute("Ch_" .. event, value)
	checkDone(player, event)
end

-- Product of every owned perk's multiplier for a field ("payMult", "billMult").
function ChallengeService.perkMult(player: Player, field: string): number
	local mult = 1
	for perkId, perk in Config.Perks do
		if perk[field] and player:GetAttribute("Perk_" .. perkId) then
			mult *= perk[field]
		end
	end
	return mult
end

-- Save/load helpers -------------------------------------------------------
function ChallengeService.events(): { string }
	local seen, list = {}, {}
	for _, id in Config.ChallengeOrder do
		local event = Config.Challenges[id].event
		if not seen[event] then
			seen[event] = true
			table.insert(list, event)
		end
	end
	return list
end

function ChallengeService.collect(player: Player)
	local data = { progress = {}, done = {}, perks = {} }
	for _, event in ChallengeService.events() do
		data.progress[event] = player:GetAttribute("Ch_" .. event) or 0
	end
	for _, id in Config.ChallengeOrder do
		if player:GetAttribute("ChDone_" .. id) then
			table.insert(data.done, id)
		end
	end
	for perkId in Config.Perks do
		if player:GetAttribute("Perk_" .. perkId) then
			table.insert(data.perks, perkId)
		end
	end
	return data
end

function ChallengeService.apply(player: Player, data: any)
	data = if type(data) == "table" then data else {}
	local progress = if type(data.progress) == "table" then data.progress else {}
	for _, event in ChallengeService.events() do
		player:SetAttribute("Ch_" .. event, tonumber(progress[event]) or 0)
	end
	for _, id in (if type(data.done) == "table" then data.done else {}) do
		if Config.Challenges[id] then
			player:SetAttribute("ChDone_" .. id, true)
		end
	end
	for _, perkId in (if type(data.perks) == "table" then data.perks else {}) do
		if Config.Perks[perkId] then
			player:SetAttribute("Perk_" .. perkId, true)
		end
	end
end

return ChallengeService

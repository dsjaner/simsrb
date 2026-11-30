--[[
	DataService — loads and saves player progress with DataStoreService.

	Saved: pesos, needs, skills, relationships, furniture layout, identity and dice state,
	district, cars and license, government IDs, night-school credits, challenges and perks.
	In Studio, enable Game Settings → Security → "Enable Studio Access to API Services"
	to test saving. Without it the game still runs; progress just isn't saved.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Bahay Buhay] DataStore unavailable, progress will not be saved:", result)
	end
end

local canSave: { [Player]: boolean } = {}

local function key(player: Player): string
	return "player_" .. player.UserId
end

function DataService.defaultProfile()
	local needs = {}
	for _, id in Config.NeedOrder do
		needs[id] = 85
	end
	return {
		Version = 3,
		Pesos = Config.StartingPesos,
		Identity = nil, -- rolled by IdentityService on first join
		IdentitySeen = false,
		Age = Config.StartAge,
		AgeDays = 0,
		Education = Config.StartEducation,
		Profession = nil,
		Needs = needs,
		Skills = {},
		Relationships = {},
		Furniture = nil, -- nil = give starter furniture
		DaysPlayed = 0,
		District = nil, -- chosen by the player (nil = not chosen yet)
		LastRollDay = 0,
		LoginStreak = 0,
		LuckToday = 7,
		HasLicense = false,
		Cars = "",
		ActiveCar = nil,
		GovIDs = {},
		StudyCredits = 0,
		BillStreak = 0,
		Challenges = nil, -- see ChallengeService.collect
	}
end

function DataService.load(player: Player)
	local data = nil
	local success = false
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(key(player))
			end)
			if ok then
				data = result
				success = true
				break
			end
			warn(string.format("[Bahay Buhay] Load failed for %s (attempt %d): %s", player.Name, attempt, tostring(result)))
			if RunService:IsStudio() then
				break -- usually "API access not enabled"; don't make testers wait
			end
			task.wait(attempt * 1.5)
		end
	end
	canSave[player] = success

	local profile = DataService.defaultProfile()
	local isNew = true
	if type(data) == "table" then
		isNew = false
		profile.Pesos = tonumber(data.Pesos) or profile.Pesos
		profile.DaysPlayed = tonumber(data.DaysPlayed) or 0
		if type(data.Needs) == "table" then
			for id in profile.Needs do
				profile.Needs[id] = tonumber(data.Needs[id]) or profile.Needs[id]
			end
		end
		profile.Skills = if type(data.Skills) == "table" then data.Skills else {}
		profile.Relationships = if type(data.Relationships) == "table" then data.Relationships else {}
		profile.Furniture = if type(data.Furniture) == "table" then data.Furniture else nil
		profile.Identity = if type(data.Identity) == "table" then data.Identity else nil
		profile.IdentitySeen = data.IdentitySeen == true
		profile.Age = tonumber(data.Age) or Config.StartAge
		profile.AgeDays = tonumber(data.AgeDays) or 0
		profile.Education = if Config.Education[data.Education] then data.Education else Config.StartEducation
		profile.Profession = if Config.Professions[data.Profession] then data.Profession else nil
		profile.District = if Config.Cities[data.District] then data.District else nil
		profile.LastRollDay = tonumber(data.LastRollDay) or 0
		profile.LoginStreak = tonumber(data.LoginStreak) or 0
		profile.LuckToday = tonumber(data.LuckToday) or 7
		profile.HasLicense = data.HasLicense == true
		profile.Cars = if type(data.Cars) == "string" then data.Cars else ""
		profile.ActiveCar = if type(data.ActiveCar) == "string" and Config.Cars[data.ActiveCar] then data.ActiveCar else nil
		profile.GovIDs = if type(data.GovIDs) == "table" then data.GovIDs else {}
		profile.StudyCredits = tonumber(data.StudyCredits) or 0
		profile.BillStreak = tonumber(data.BillStreak) or 0
		profile.Challenges = if type(data.Challenges) == "table" then data.Challenges else nil
	end
	return profile, isNew
end

-- Push a profile into player attributes (the live source of truth while playing).
function DataService.apply(player: Player, profile)
	player:SetAttribute("Pesos", profile.Pesos)
	player:SetAttribute("DaysPlayed", profile.DaysPlayed)
	player:SetAttribute("IdentitySeen", profile.IdentitySeen)
	player:SetAttribute("Age", profile.Age)
	player:SetAttribute("AgeDays", profile.AgeDays)
	player:SetAttribute("Education", profile.Education)
	player:SetAttribute("Profession", profile.Profession)
	player:SetAttribute("District", profile.District)
	player:SetAttribute("LastRollDay", profile.LastRollDay)
	player:SetAttribute("LoginStreak", profile.LoginStreak)
	-- today's luck only lasts for the day it was rolled
	local today = math.floor(os.time() / 86400)
	player:SetAttribute("LuckToday", if profile.LastRollDay == today then profile.LuckToday else 7)
	player:SetAttribute("HasLicense", profile.HasLicense)
	player:SetAttribute("Cars", profile.Cars)
	player:SetAttribute("ActiveCar", profile.ActiveCar)
	for id in Config.GovIds do
		player:SetAttribute("GovID_" .. id, profile.GovIDs[id] == true)
	end
	player:SetAttribute("StudyCredits", profile.StudyCredits)
	player:SetAttribute("BillStreak", profile.BillStreak)
	for _, id in Config.NeedOrder do
		player:SetAttribute("Need_" .. id, profile.Needs[id])
	end
	for id in Config.Skills do
		player:SetAttribute("Skill_" .. id, tonumber(profile.Skills[id]) or 0)
	end
	for _, npc in Config.NPCs do
		player:SetAttribute("Rel_" .. npc.id, tonumber(profile.Relationships[npc.id]) or 0)
	end
end

function DataService.collect(player: Player, furniture: { any }, identity: any, challenges: any)
	local profile = DataService.defaultProfile()
	profile.Identity = identity
	profile.Challenges = challenges
	profile.District = player:GetAttribute("District")
	profile.LastRollDay = player:GetAttribute("LastRollDay") or 0
	profile.LoginStreak = player:GetAttribute("LoginStreak") or 0
	profile.LuckToday = player:GetAttribute("LuckToday") or 7
	profile.HasLicense = player:GetAttribute("HasLicense") == true
	profile.Cars = player:GetAttribute("Cars") or ""
	profile.ActiveCar = player:GetAttribute("ActiveCar")
	for id in Config.GovIds do
		profile.GovIDs[id] = player:GetAttribute("GovID_" .. id) == true
	end
	profile.StudyCredits = player:GetAttribute("StudyCredits") or 0
	profile.BillStreak = player:GetAttribute("BillStreak") or 0
	profile.IdentitySeen = player:GetAttribute("IdentitySeen") == true
	profile.Age = player:GetAttribute("Age") or Config.StartAge
	profile.AgeDays = player:GetAttribute("AgeDays") or 0
	profile.Education = player:GetAttribute("Education") or Config.StartEducation
	profile.Profession = player:GetAttribute("Profession")
	profile.Pesos = player:GetAttribute("Pesos") or 0
	profile.DaysPlayed = player:GetAttribute("DaysPlayed") or 0
	for _, id in Config.NeedOrder do
		profile.Needs[id] = math.floor((player:GetAttribute("Need_" .. id) or 85) * 10) / 10
	end
	for id in Config.Skills do
		profile.Skills[id] = player:GetAttribute("Skill_" .. id) or 0
	end
	for _, npc in Config.NPCs do
		profile.Relationships[npc.id] = player:GetAttribute("Rel_" .. npc.id) or 0
	end
	profile.Furniture = furniture
	return profile
end

function DataService.save(player: Player, furniture: { any }, identity: any, challenges: any)
	if not store or not canSave[player] or not player:GetAttribute("Loaded") then
		return
	end
	local profile = DataService.collect(player, furniture, identity, challenges)
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return profile
		end)
	end)
	if not ok then
		warn("[Bahay Buhay] Save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

function DataService.release(player: Player)
	canSave[player] = nil
end

return DataService

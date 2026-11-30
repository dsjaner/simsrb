--[[
	Bahay Buhay — a Filipino-themed life simulation.
	Server entry point: builds the world and wires all services together.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local Services = script.Parent:WaitForChild("Services")
local Remotes = require(Services.Remotes)
local Overhead = require(Services.Overhead)
local NeedsService = require(Services.NeedsService)
local ActionService = require(Services.ActionService)
local StationService = require(Services.StationService)
local LotService = require(Services.LotService)
local BuildService = require(Services.BuildService)
local DataService = require(Services.DataService)
local TimeService = require(Services.TimeService)
local NPCService = require(Services.NPCService)
local WorldBuilder = require(Services.WorldBuilder)
local VehicleService = require(Services.VehicleService)
local IdentityService = require(Services.IdentityService)
local CareerService = require(Services.CareerService)
local ChallengeService = require(Services.ChallengeService)
local WorkService = require(Services.WorkService)
local TrashService = require(Services.TrashService)

NeedsService.bind(ActionService)

-- 1) World (one city, three districts)
StationService.init()
VehicleService.init()
WorldBuilder.build()
TrashService.init()
LotService.init()
NPCService.init()
TimeService.init()

-- 2) Systems
ActionService.init()
WorkService.init()
NeedsService.start()
BuildService.init()
IdentityService.init()
CareerService.init()

--------------------------------------------------------------------------
-- Players
--------------------------------------------------------------------------
local pendingFurniture: { [Player]: any } = {}

local function teleportHome(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local lot = LotService.get(player)
	local target = if lot
		then LotService.spawnCFrame(lot)
		else CFrame.new(Config.city(player:GetAttribute("District")).spawn)
	ActionService.stop(player, "cancel")
	-- with StreamingEnabled, load the destination for this player before moving them there
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 5)
	end)
	character:PivotTo(target)
end

local function onCharacterAdded(player: Player, character: Model)
	task.spawn(function()
		Overhead.attach(character)
		Overhead.setAge(player, player:GetAttribute("Age"))
	end)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.WalkSpeed = Config.WalkSpeed
	end
	character:WaitForChild("HumanoidRootPart", 10)
	task.wait() -- let the default spawn finish before moving the character
	teleportHome(player)
end

local function onPlayerAdded(player: Player)
	player.CameraMaxZoomDistance = 90

	local profile, isNew = DataService.load(player)
	if not player.Parent then
		return -- left while loading
	end

	-- Dais ng Kapalaran: roll a starting life once, the first time we see this player
	local identity = IdentityService.sanitize(profile.Identity)
	if not identity then
		identity = IdentityService.roll()
		profile.IdentitySeen = false
		if isNew then
			profile.Pesos = Config.YamanEffects.startingPesos[identity.Yaman]
			profile.Education = Config.StartEducationByYaman[identity.Yaman]
		end
	end
	DataService.apply(player, profile)
	IdentityService.apply(player, identity)
	ChallengeService.apply(player, profile.Challenges)
	IdentityService.checkDaily(player)
	player:GetAttributeChangedSignal("Age"):Connect(function()
		Overhead.setAge(player, player:GetAttribute("Age"))
	end)

	-- your home: only once you've chosen a district (new players pick after the dice)
	local lot = nil
	if profile.District then
		lot = LotService.assign(player, profile.District)
		if lot then
			BuildService.load(player, profile.Furniture)
		end
	end
	pendingFurniture[player] = if lot then nil else profile.Furniture

	player:SetAttribute("Loaded", true)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end

	task.delay(3, function()
		if not player.Parent then
			return
		end
		if player:GetAttribute("IdentitySeen") then
			Remotes.notify(player, "🏠 Maligayang pagbabalik, " .. player.DisplayName .. "!", "good")
		end
		if profile.District and not lot then
			Remotes.notify(player, "Puno na ang mga lote sa server na ito. Makikitira ka muna (subukan ang ibang server).", "warn")
		elseif lot and lot.city ~= profile.District then
			Remotes.notify(player, "🏠 Puno ang " .. Config.city(profile.District).name .. " sa server na ito, kaya sa " .. Config.city(lot.city).name .. " ka muna.", "info")
		end
	end)
end

-- Choosing (or changing) the district you live in. The first choice is free.
local function chooseDistrict(player: Player, districtId: any)
	if type(districtId) ~= "string" or not Config.Cities[districtId] or not player:GetAttribute("Loaded") then
		return
	end
	local current = LotService.get(player)
	if current and current.city == districtId then
		Remotes.notify(player, "Dito ka na nakatira.", "info")
		return
	end
	if LotService.freeIn(districtId) == 0 then
		Remotes.notify(player, "Puno na ang " .. Config.city(districtId).name .. " sa server na ito. Pumili ng iba.", "warn")
		return
	end
	local firstTime = player:GetAttribute("District") == nil
	if not firstTime then
		local pesos = player:GetAttribute("Pesos") or 0
		if pesos < Config.MoveFee then
			Remotes.notify(player, "💸 Kailangan mo ng " .. Util.formatPesos(Config.MoveFee) .. " para sa lipat-bahay.", "bad")
			return
		end
		player:SetAttribute("Pesos", pesos - Config.MoveFee)
	end
	-- bring your furniture with you
	local furniture = if current then BuildService.serialize(player) else pendingFurniture[player]
	pendingFurniture[player] = nil
	if current then
		LotService.release(player)
	end
	player:SetAttribute("District", districtId)
	local lot = LotService.assign(player, districtId)
	if lot then
		BuildService.load(player, furniture)
		teleportHome(player)
	end
	local city = Config.city(districtId)
	Remotes.notify(player, string.format("%s Bagong tahanan sa %s! Upa: %s kada araw.", city.icon, city.name, Util.formatPesos(city.rent)), "good")
end

local function savePlayer(player: Player)
	local furniture = if LotService.get(player) then BuildService.serialize(player) else pendingFurniture[player]
	DataService.save(player, furniture, IdentityService.collect(player), ChallengeService.collect(player))
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	ActionService.stop(player, "leave")
	savePlayer(player) -- must happen before the lot is cleared
	LotService.release(player)
	DataService.release(player)
	pendingFurniture[player] = nil
end)

Remotes.ChooseDistrict.OnServerEvent:Connect(chooseDistrict)

Remotes.GoHome.OnServerEvent:Connect(function(player)
	if LotService.get(player) then
		teleportHome(player)
	else
		Remotes.notify(player, "Wala ka pang tirahan. Pumunta sa Barangay Hall o City Hall para pumili ng distrito.", "warn")
	end
end)

-- Autosave
task.spawn(function()
	while true do
		task.wait(Config.AutosaveSeconds)
		for _, player in Players:GetPlayers() do
			task.spawn(savePlayer, player)
		end
	end
end)

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			savePlayer(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.2)
	end
end)

--------------------------------------------------------------------------
-- Every morning: bills, relationship decay, greeting
--------------------------------------------------------------------------
TimeService.onMorning(function(day)
	for _, player in Players:GetPlayers() do
		if not player:GetAttribute("Loaded") then
			continue
		end
		player:SetAttribute("DaysPlayed", (player:GetAttribute("DaysPlayed") or 0) + 1)
		player:SetAttribute("EarnedToday", 0)

		IdentityService.morningAllowance(player)

		-- aging: one year every Config.DaysPerYear mornings you're online for
		local ageDays = (player:GetAttribute("AgeDays") or 0) + 1
		if ageDays >= Config.DaysPerYear then
			ageDays = 0
			local age = (player:GetAttribute("Age") or Config.StartAge) + 1
			player:SetAttribute("Age", age)
			Remotes.notify(player, string.format("🎂 Maligayang kaarawan! %d taong gulang ka na.", age), "good")
		end
		player:SetAttribute("AgeDays", ageDays)

		-- adulting bills: upa (rent) + kuryente at tubig + car upkeep, minus the Matipid perk
		local lot = LotService.get(player)
		local city = Config.city(lot and lot.city)
		local utilities = (Config.BillBase + Config.BillPerFurniture * BuildService.count(player)) * city.costMult
		local rent = if lot then city.rent else 0
		local carUpkeep = Config.CarUpkeepPerDay * VehicleService.ownedCount(player)
		local bill = math.floor((utilities + rent + carUpkeep) * ChallengeService.perkMult(player, "billMult") + 0.5)
		local pesos = player:GetAttribute("Pesos") or 0
		local paid = math.min(bill, pesos)
		player:SetAttribute("Pesos", pesos - paid)

		Remotes.notify(player, string.format("☀️ Magandang umaga! Araw %d na.", day), "info")
		if paid < bill then
			Remotes.notify(player, "⚠️ Kulang ang pambayad sa upa at bills! Magtrabaho ka na.", "bad")
			NeedsService.add(player, "Fun", -15)
			player:SetAttribute("BillStreak", 0)
			ChallengeService.set(player, "billStreak", 0)
		else
			local streak = (player:GetAttribute("BillStreak") or 0) + 1
			player:SetAttribute("BillStreak", streak)
			ChallengeService.setAtLeast(player, "billStreak", streak)
			Remotes.notify(player, string.format("🧾 Bayad na ang upa at bills: %s (upa %s, kuryente't tubig, %s)",
				Util.formatPesos(bill), Util.formatPesos(rent), if carUpkeep > 0 then "gasolina " .. Util.formatPesos(carUpkeep) else "walang kotse"), "info")
		end
		ChallengeService.setAtLeast(player, "savings", player:GetAttribute("Pesos") or 0)

		for _, npc in Config.NPCs do
			local key = "Rel_" .. npc.id
			player:SetAttribute(key, math.max(0, (player:GetAttribute(key) or 0) - Config.RelationshipDailyDecay))
		end
	end
end)

-- Ipon Challenge: check savings every so often, not only in the morning
task.spawn(function()
	while true do
		task.wait(10)
		for _, player in Players:GetPlayers() do
			if player:GetAttribute("Loaded") then
				ChallengeService.setAtLeast(player, "savings", player:GetAttribute("Pesos") or 0)
			end
		end
	end
end)

print(string.format("[%s v%s] Handa na ang %s!", Config.GameName, Config.Version, Config.CityName))

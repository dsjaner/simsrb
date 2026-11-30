--[[
	VehicleService — getting around the one big city.

	CARS (sariling sasakyan)
	  • Get a driver's license at the LTO (ActionService "LicenseExam"), then buy a car
	    at the Casa in Sentro. Owned cars are saved.
	  • The 🚗 button brings your car out next to you (press again to put it away).
	  • Only the owner can drive. Friends can hop in the passenger seats.
	  • While you drive, your client simulates the car (network ownership), see client/CarDrive.
	  • Each owned car adds Config.CarUpkeepPerDay to the morning bills (gas + rehistro).

	JEEPNEY STOPS (for players without a car)
	  • Every district has a stop. Pick a destination, pay ₱13 per district crossed,
	    and after a short ride you're there. A ride may bring a surprise event,
	    weighted by Swerte and today's luck.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local Util = require(ReplicatedStorage.Shared.Util)
local Remotes = require(script.Parent.Remotes)
local NeedsService = require(script.Parent.NeedsService)
local ActionService = require(script.Parent.ActionService)
local ChallengeService = require(script.Parent.ChallengeService)
local IdentityService = require(script.Parent.IdentityService)

local VehicleService = {}

local folder: Folder
local cars: { [Player]: Model } = {}
local stops: { [string]: CFrame } = {}
local riding: { [Player]: boolean } = {}
local lastSpawn: { [Player]: number } = {}
local rng = Random.new()

--------------------------------------------------------------------------
-- Ownership (saved as a comma-separated attribute "Cars")
--------------------------------------------------------------------------
function VehicleService.owned(player: Player): { string }
	local list = {}
	for id in string.gmatch(player:GetAttribute("Cars") or "", "[^,]+") do
		if Config.Cars[id] then
			table.insert(list, id)
		end
	end
	return list
end

function VehicleService.ownedCount(player: Player): number
	return #VehicleService.owned(player)
end

local function owns(player: Player, carId: string): boolean
	return table.find(VehicleService.owned(player), carId) ~= nil
end

local function buyCar(player: Player, carId: any): (boolean, string)
	local car = type(carId) == "string" and Config.Cars[carId]
	if not car then
		return false, "Walang ganyang kotse."
	end
	if not player:GetAttribute("HasLicense") then
		return false, "🪪 Kailangan mo muna ng driver's license. Mag-exam sa LTO."
	end
	if owns(player, carId) then
		return false, "Meron ka nang " .. car.name .. "."
	end
	local pesos = player:GetAttribute("Pesos") or 0
	if pesos < car.price then
		return false, "💸 Kulang ang pera mo. Kailangan mo ng " .. Util.formatPesos(car.price) .. ". Ipon pa!"
	end
	player:SetAttribute("Pesos", pesos - car.price)
	local list = VehicleService.owned(player)
	table.insert(list, carId)
	player:SetAttribute("Cars", table.concat(list, ","))
	player:SetAttribute("ActiveCar", carId)
	ChallengeService.record(player, "car")
	return true, string.format("%s Sa'yo na ang %s! Pindutin ang 🚗 Kotse para ilabas ito.", car.icon, car.name)
end

--------------------------------------------------------------------------
-- Spawning
--------------------------------------------------------------------------
local function despawn(player: Player)
	local car = cars[player]
	cars[player] = nil
	if car then
		car:Destroy()
	end
end

local function groundBelow(position: Vector3, ignore: { Instance }): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(position + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	return hit and hit.Position
end

local function parkedState(car: Model)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not chassis then
		return
	end
	local move = chassis:FindFirstChild("Move") :: LinearVelocity?
	local turn = chassis:FindFirstChild("Turn") :: AngularVelocity?
	if move then
		move.PlaneVelocity = Vector2.zero
	end
	if turn then
		turn.AngularVelocity = Vector3.zero
	end
end

local function hookUp(player: Player, car: Model, def)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local drive = car:FindFirstChild("DriveSeat") :: VehicleSeat
	car:SetAttribute("OwnerUserId", player.UserId)
	car:SetAttribute("MaxSpeed", def.speed)
	car:SetAttribute("TurnRate", def.turn)

	drive:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = drive.Occupant
		if not humanoid then
			parkedState(car)
			pcall(function()
				chassis:SetNetworkOwner(nil)
			end)
			return
		end
		local who = Players:GetPlayerFromCharacter(humanoid.Parent)
		if who ~= player then
			local weld = drive:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
			humanoid.Sit = false
			humanoid.Jump = true
			if who then
				Remotes.notify(who, "🚗 Hindi sa'yo ang kotseng ito. Sumakay ka sa upuan ng pasahero.", "warn")
			end
			return
		end
		ActionService.stop(player, "cancel")
		pcall(function()
			chassis:SetNetworkOwner(player)
		end)
	end)

	-- prompt: owner drives, anyone else rides along
	local promptParent = car:FindFirstChild("PromptPart", true) :: BasePart?
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sumakay"
	prompt.ObjectText = def.name .. " ni " .. player.DisplayName
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = promptParent or chassis
	prompt.Triggered:Connect(function(who)
		local character = who.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then
			return
		end
		ActionService.stop(who, "cancel")
		if who == player and not drive.Occupant then
			drive:Sit(humanoid)
			Remotes.notify(who, "🚗 W/S para umandar at umatras, A/D para lumiko. Space para bumaba.", "info")
			return
		end
		for _, seat in car:GetDescendants() do
			if seat:IsA("Seat") and seat.Name == "PassengerSeat" and not seat.Occupant then
				seat:Sit(humanoid)
				if who ~= player then
					NeedsService.add(who, "Social", 5)
				end
				return
			end
		end
		Remotes.notify(who, "Puno na ang kotse!", "warn")
	end)
end

local function spawnCar(player: Player, carId: any)
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < 2 then
		return
	end
	lastSpawn[player] = now

	if cars[player] and (carId == nil or cars[player]:GetAttribute("CarId") == carId) then
		despawn(player)
		Remotes.notify(player, "🅿️ Naiparada mo na ang kotse mo.", "info")
		return
	end
	local list = VehicleService.owned(player)
	if #list == 0 then
		Remotes.notify(player, "🚗 Wala ka pang kotse. Kumuha muna ng lisensya sa LTO, tapos bumili sa Casa sa Sentro.", "warn")
		return
	end
	local id = if type(carId) == "string" and owns(player, carId) then carId
		elseif owns(player, player:GetAttribute("ActiveCar") or "") then player:GetAttribute("ActiveCar")
		else list[1]
	local def = Config.Cars[id]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.SeatPart then
		return
	end
	despawn(player)

	-- put it beside the player, on the ground, facing the same way
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then
		look = Vector3.new(0, 0, -1)
	end
	look = look.Unit
	local right = look:Cross(Vector3.yAxis)
	local spot = root.Position + right * 8
	local ground = groundBelow(spot, { character, folder })
	if not ground then
		Remotes.notify(player, "Walang mapaparadahan dito. Lumipat ka sa kalsada.", "warn")
		return
	end

	local plate = string.format("%s %04d", string.upper(string.sub(player.Name, 1, 3)), player.UserId % 10000)
	local car = Models.build("Car", def.style, def.color, plate)
	car.Name = player.Name .. "_Kotse"
	car:SetAttribute("CarId", id)
	car:PivotTo(CFrame.lookAt(ground + Vector3.new(0, 0.3, 0), ground + Vector3.new(0, 0.3, 0) + look))
	hookUp(player, car, def)
	car.Parent = folder
	cars[player] = car
	player:SetAttribute("ActiveCar", id)
	Remotes.notify(player, def.icon .. " Inilabas mo ang " .. def.name .. ". Lumapit at pindutin ang E para magmaneho.", "good")
end

--------------------------------------------------------------------------
-- Jeepney stops
--------------------------------------------------------------------------
local function districtIndex(id: string): number
	return table.find(Config.CityOrder, id) or 1
end

function VehicleService.fare(from: string, to: string): number
	return math.abs(districtIndex(from) - districtIndex(to)) * Config.JeepFarePerHop
end

local function pickEvent(player: Player)
	local swerte = player:GetAttribute("Swerte") or 2
	local luck = IdentityService.luck(player)
	local goodMult = (Config.SwerteEffects.goodEventMult[swerte] or 1) * luck.goodMult
	local badMult = (Config.SwerteEffects.badEventMult[swerte] or 1) * luck.badMult
	local total = 0
	for _, e in Config.TripEvents do
		total += e.weight * (if e.good then goodMult else badMult)
	end
	local roll = rng:NextNumber() * total
	for _, e in Config.TripEvents do
		roll -= e.weight * (if e.good then goodMult else badMult)
		if roll <= 0 then
			return e
		end
	end
	return Config.TripEvents[1]
end

local function applyEvent(player: Player, event)
	local text = event.text
	if event.pesos then
		local amount = rng:NextInteger(event.pesos[1], event.pesos[2])
		local pesos = player:GetAttribute("Pesos") or 0
		if amount < 0 then
			amount = -math.min(-amount, pesos)
			if amount == 0 then
				Remotes.notify(player, "😅 Muntik ka nang madukutan, pero wala ka namang pera. Haha!", "info")
				return
			end
		end
		player:SetAttribute("Pesos", pesos + amount)
		text = string.format(text, Util.formatPesos(math.abs(amount)))
	end
	if event.effects then
		for need, delta in event.effects do
			NeedsService.add(player, need, delta)
		end
	end
	Remotes.notify(player, text, if event.good then "good" else "bad")
end

local function rideJeep(player: Player, stop: any, destination: any)
	if riding[player] or typeof(stop) ~= "Instance" or not stop:IsA("Model") or stop:GetAttribute("StationId") ~= "JeepStop" then
		return
	end
	local from = stop:GetAttribute("City")
	if type(destination) ~= "string" or not Config.Cities[destination] or destination == from or not stops[destination] then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or (root.Position - stop:GetPivot().Position).Magnitude > 20 then
		Remotes.notify(player, "Lumapit ka muna sa sakayan.", "warn")
		return
	end
	local fare = VehicleService.fare(from, destination)
	local pesos = player:GetAttribute("Pesos") or 0
	if pesos < fare then
		Remotes.notify(player, "💸 Kulang ang pamasahe mo (" .. Util.formatPesos(fare) .. "). Lakarin mo na lang!", "bad")
		return
	end
	ActionService.stop(player, "cancel")
	player:SetAttribute("Pesos", pesos - fare)
	riding[player] = true
	local city = Config.city(destination)
	Remotes.notify(player, string.format("🚙 \"Bayad po!\" Sumakay ka papuntang %s %s (%s).", city.icon, city.name, Util.formatPesos(fare)), "info")
	root.Anchored = true

	task.wait(Config.JeepRideSeconds / 2)
	if player.Parent and rng:NextNumber() < Config.JeepEventChance then
		applyEvent(player, pickEvent(player))
	end
	task.wait(Config.JeepRideSeconds / 2)
	riding[player] = nil
	if not player.Parent or not root.Parent then
		return
	end
	local target = stops[destination] * CFrame.new(0, 3.5, 6)
	pcall(function()
		player:RequestStreamAroundAsync(target.Position, 5)
	end)
	root.Anchored = false
	character:PivotTo(target)
	Remotes.notify(player, string.format("📍 \"Para po!\" Nandito ka na sa %s %s.", city.icon, city.name), "good")
end

-- Called by WorldBuilder for each district's stop.
function VehicleService.addStop(districtId: string, cf: CFrame)
	stops[districtId] = cf
end

--------------------------------------------------------------------------
function VehicleService.init()
	folder = Instance.new("Folder")
	folder.Name = "Kotse"
	folder.Parent = workspace

	Remotes.BuyCar.OnServerInvoke = buyCar
	Remotes.SpawnCar.OnServerEvent:Connect(spawnCar)
	Remotes.RideJeep.OnServerEvent:Connect(rideJeep)
	Players.PlayerRemoving:Connect(function(player)
		despawn(player)
		riding[player] = nil
		lastSpawn[player] = nil
	end)
end

return VehicleService

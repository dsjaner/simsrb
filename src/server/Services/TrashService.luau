--[[
	TrashService — kalat (litter) along the roads. Walk up to a piece and press "Pulutin"
	to pick it up for a few pesos. Picked-up trash comes back somewhere else after a while,
	so there is always something to clean. Counts toward the "Malinis na Lungsod" challenge.

	WorldBuilder registers the spots (sidewalks and roadsides) with TrashService.addSpot.
	TrashService.init() then scatters Config.Trash.perDistrict pieces per district.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local Util = require(ReplicatedStorage.Shared.Util)
local Remotes = require(script.Parent.Remotes)
local ChallengeService = require(script.Parent.ChallengeService)
local IdentityService = require(script.Parent.IdentityService)

local TrashService = {}

local rng = Random.new()
local folder: Folder
-- area id → list of spots; each spot = { pos = Vector3, taken = boolean }
local spots: { [string]: { any } } = {}
local totalWeight = 0
for _, kind in Config.Trash.kinds do
	totalWeight += kind.weight
end

function TrashService.addSpot(area: string, pos: Vector3)
	spots[area] = spots[area] or {}
	table.insert(spots[area], { pos = pos, taken = false })
end

local function pickKind()
	local roll = rng:NextNumber() * totalWeight
	for _, kind in Config.Trash.kinds do
		roll -= kind.weight
		if roll <= 0 then
			return kind
		end
	end
	return Config.Trash.kinds[1]
end

local spawnIn: (area: string) -> ()

local function pickUp(player: Player, model: Model, spot, kind, area: string)
	if model:GetAttribute("Taken") then
		return
	end
	model:SetAttribute("Taken", true)
	model:Destroy()
	spot.taken = false

	local pay = rng:NextInteger(Config.Trash.pay[1], Config.Trash.pay[2])
	if (player:GetAttribute("Swerte") or 2) >= 3 then
		pay += 1
	end
	if (IdentityService.luck(player).goodMult or 1) > 1 then
		pay += 1
	end
	player:SetAttribute("Pesos", (player:GetAttribute("Pesos") or 0) + pay)
	player:SetAttribute("EarnedToday", (player:GetAttribute("EarnedToday") or 0) + pay)
	Remotes.notify(player, string.format("🧹 Pinulot mo ang %s. +%s", kind.label, Util.formatPesos(pay)), "good")
	ChallengeService.record(player, "trash")

	local delaySeconds = rng:NextNumber(Config.Trash.respawnSeconds[1], Config.Trash.respawnSeconds[2])
	task.delay(delaySeconds, spawnIn, area)
end

function spawnIn(area: string)
	local list = spots[area]
	if not list or #list == 0 then
		return
	end
	-- find a free spot (a few tries is plenty)
	local spot
	for _ = 1, 12 do
		local s = list[rng:NextInteger(1, #list)]
		if not s.taken then
			spot = s
			break
		end
	end
	if not spot then
		return
	end
	spot.taken = true
	local kind = pickKind()
	local model = Models.build("Trash", kind.id, rng:NextInteger(1, 99999))
	model:PivotTo(CFrame.new(spot.pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))))
	model.Parent = folder

	local promptPart = model:FindFirstChild("PromptPart") :: BasePart
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pulutin"
	prompt.ObjectText = "🗑️ " .. kind.label
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = promptPart
	prompt.Triggered:Connect(function(player)
		pickUp(player, model, spot, kind, area)
	end)
end

function TrashService.init()
	folder = Instance.new("Folder")
	folder.Name = "Kalat"
	folder.Parent = workspace
	for area in spots do
		local count = if string.sub(area, 1, 6) == "Avenue" then Config.Trash.perAvenue else Config.Trash.perDistrict
		for _ = 1, math.min(count, #spots[area]) do
			spawnIn(area)
		end
	end
end

return TrashService

--[[
	NPCService — the neighbours (mga kapitbahay) who wander the barangay.
	Talk to them to raise Pakikisama and build a relationship.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local StationService = require(script.Parent.StationService)

local NPCService = {}

local C = Color3.fromRGB

-- Roblox's default R15 animation ids (the same ones the stock Animate script uses).
local WALK_ANIM = "rbxassetid://507777826"
local IDLE_ANIM = "rbxassetid://507766388"

local function weldTo(head: BasePart, part: BasePart, offset: CFrame)
	part.Anchored = false
	part.CanCollide = false
	part.Massless = true
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = head.Parent
end

local function addAccessory(model: Model, kind: string?)
	local head = model:FindFirstChild("Head") :: BasePart?
	local torso = (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")) :: BasePart?
	if not head then
		return
	end
	if kind == "Salakot" then
		-- traditional wide farmer's hat
		weldTo(head, Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 3.2, 3.2), Color = C(205, 170, 100), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.pi / 2))
		weldTo(head, Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.6, 1.6), Color = C(185, 150, 85), Material = Enum.Material.Fabric }),
			CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.pi / 2))
	elseif kind == "Bun" then
		weldTo(head, Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), Color = C(200, 200, 205), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.2, 0.15))
		weldTo(head, Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7), Color = C(200, 200, 205), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.5, 0.7))
	elseif kind == "Towel" and torso then
		weldTo(torso, Util.part({ Size = Vector3.new(0.6, 0.15, 1.4), Color = C(245, 245, 245), Material = Enum.Material.Fabric }),
			CFrame.new(0.55, 1.05, 0))
		weldTo(head, Util.part({ Size = Vector3.new(1.3, 0.35, 1.3), Color = C(40, 80, 160), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.65, 0))
	elseif kind == "Apron" and torso then
		weldTo(torso, Util.part({ Size = Vector3.new(1.6, 1.8, 0.1), Color = C(255, 240, 200), Material = Enum.Material.Fabric }),
			CFrame.new(0, -0.6, -0.55))
	elseif kind == "Cap" then
		weldTo(head, Util.part({ Size = Vector3.new(1.3, 0.4, 1.3), Color = C(30, 60, 140), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.65, 0))
		weldTo(head, Util.part({ Size = Vector3.new(1.1, 0.1, 0.7), Color = C(30, 60, 140), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.5, -0.85))
	elseif kind == "Guard" then
		weldTo(head, Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 1.5, 1.5), Color = C(25, 30, 60), Material = Enum.Material.Fabric }),
			CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.pi / 2))
		weldTo(head, Util.part({ Size = Vector3.new(1.1, 0.1, 0.6), Color = C(15, 15, 20), Material = Enum.Material.SmoothPlastic }),
			CFrame.new(0, 0.5, -0.8))
	elseif kind == "Helmet" then
		weldTo(head, Util.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.4, 1.7), Color = C(250, 200, 40), Material = Enum.Material.SmoothPlastic }),
			CFrame.new(0, 0.35, 0))
	elseif kind == "Glasses" then
		weldTo(head, Util.part({ Size = Vector3.new(1.1, 0.25, 0.08), Color = C(20, 20, 25), Material = Enum.Material.SmoothPlastic }),
			CFrame.new(0, 0.15, -0.62))
	elseif kind == "Taho" and torso then
		-- the taho vendor's pole with two buckets, over the shoulder
		local pole = Util.part({ Size = Vector3.new(0.2, 0.2, 5), Color = C(150, 110, 60), Material = Enum.Material.Wood })
		weldTo(torso, pole, CFrame.new(0.6, 1.1, 0))
		for _, z in { -2.2, 2.2 } do
			weldTo(torso, Util.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 1.3, 1.3), Color = C(200, 200, 205), Material = Enum.Material.Metal }),
				CFrame.new(0.6, 0.2, z) * CFrame.Angles(0, 0, math.pi / 2))
		end
	end
end

local function buildRig(def): Model?
	local ok, result = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = def.skin
		desc.LeftArmColor = def.skin
		desc.RightArmColor = def.skin
		desc.TorsoColor = def.shirt
		desc.LeftLegColor = def.pants
		desc.RightLegColor = def.pants
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and result then
		return result
	end
	warn("[Bahay Buhay] Could not build NPC rig for " .. def.name .. ": " .. tostring(result))
	return nil
end

local function speechBubble(model: Model)
	local head = model:FindFirstChild("Head")
	if not head then
		return nil
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Speech"
	gui.Size = UDim2.new(8, 0, 1.6, 0)
	gui.StudsOffset = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 60
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.new(1, 1, 1)
	label.TextColor3 = C(40, 30, 30)
	label.Font = Enum.Font.GothamMedium
	label.TextScaled = true
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.4, 0)
	corner.Parent = label
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.05, 0)
	pad.PaddingRight = UDim.new(0.05, 0)
	pad.Parent = label
	gui.Parent = head
	return gui
end

local function say(gui: BillboardGui?, text: string)
	if not gui then
		return
	end
	(gui:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = text
	gui.Enabled = true
	task.delay(4, function()
		if gui.Parent then
			gui.Enabled = false
		end
	end)
end

local function playAnimations(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local ok = pcall(function()
		local walk = Instance.new("Animation")
		walk.AnimationId = WALK_ANIM
		local idle = Instance.new("Animation")
		idle.AnimationId = IDLE_ANIM
		local walkTrack = animator:LoadAnimation(walk)
		local idleTrack = animator:LoadAnimation(idle)
		idleTrack.Looped = true
		walkTrack.Looped = true
		idleTrack:Play()
		humanoid.Running:Connect(function(speed)
			if speed > 0.5 then
				if not walkTrack.IsPlaying then
					walkTrack:Play(0.2)
				end
			elseif walkTrack.IsPlaying then
				walkTrack:Stop(0.2)
			end
		end)
	end)
	if not ok then
		warn("[Bahay Buhay] NPC animations unavailable")
	end
end

local function wander(model: Model, def, humanoid: Humanoid, root: BasePart, speech)
	local home = def.home
	local radius = def.radius or 14
	local talkingTo = nil
	while model.Parent do
		local userId = model:GetAttribute("InUseBy")
		if userId then
			if talkingTo ~= userId then
				talkingTo = userId
				say(speech, def.lines[math.random(1, #def.lines)])
			end
			humanoid:MoveTo(root.Position)
			local player = Players:GetPlayerByUserId(userId)
			local otherRoot = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot then
				local pos = root.Position
				local target = Vector3.new(otherRoot.Position.X, pos.Y, otherRoot.Position.Z)
				if (target - pos).Magnitude > 0.5 then
					root.CFrame = CFrame.lookAt(pos, target)
				end
			end
			task.wait(0.5)
		else
			talkingTo = nil
			local angle = math.random() * math.pi * 2
			local dist = math.random() * radius
			humanoid:MoveTo(home + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist))
			local reached = false
			local conn = humanoid.MoveToFinished:Connect(function()
				reached = true
			end)
			local t0 = os.clock()
			while not reached and os.clock() - t0 < 8 and not model:GetAttribute("InUseBy") do
				task.wait(0.2)
			end
			conn:Disconnect()
			if math.random() < 0.25 and not model:GetAttribute("InUseBy") then
				say(speech, def.lines[math.random(1, #def.lines)])
			end
			local idleUntil = os.clock() + math.random(2, 6)
			while os.clock() < idleUntil and not model:GetAttribute("InUseBy") do
				task.wait(0.2)
			end
		end
	end
end


--------------------------------------------------------------------------
-- Crowd: passers-by who walk up and down a street (not talkable)
--------------------------------------------------------------------------
local SKINS = { C(205, 155, 120), C(190, 135, 98), C(170, 115, 80), C(150, 100, 68), C(215, 170, 135) }
local function crowdWalker(folder: Folder, rng: Random, origin: Vector3, lane)
	local def = {
		name = Config.Crowd.names[rng:NextInteger(1, #Config.Crowd.names)],
		skin = SKINS[rng:NextInteger(1, #SKINS)],
		shirt = Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.3, 0.8), rng:NextNumber(0.5, 0.95)),
		pants = Color3.fromHSV(rng:NextNumber(0.55, 0.7), rng:NextNumber(0.2, 0.6), rng:NextNumber(0.2, 0.5)),
	}
	local model = buildRig(def)
	if not model then
		return
	end
	model.Name = "Dumadaan"
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.DisplayName = def.name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.WalkSpeed = rng:NextNumber(6, 11)
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	if rng:NextNumber() < 0.4 then
		addAccessory(model, if rng:NextNumber() < 0.5 then "Cap" else "Glasses")
	end
	local z, fromX, toX = origin.Z + lane[1], origin.X + lane[2], origin.X + lane[3]
	local function laneSpot()
		return Vector3.new(rng:NextNumber(fromX, toX), 0.3, z + rng:NextNumber(-2, 2))
	end
	model:PivotTo(CFrame.new(laneSpot() + Vector3.new(0, 3, 0)))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	playAnimations(humanoid)
	local speech = speechBubble(model)
	while model.Parent do
		humanoid:MoveTo(laneSpot())
		local reached = false
		local conn = humanoid.MoveToFinished:Connect(function()
			reached = true
		end)
		local t0 = os.clock()
		while not reached and os.clock() - t0 < 12 do
			task.wait(0.3)
		end
		conn:Disconnect()
		if rng:NextNumber() < 0.15 then
			say(speech, Config.Crowd.lines[rng:NextInteger(1, #Config.Crowd.lines)])
		end
		task.wait(rng:NextNumber(1, 5))
	end
end

local function spawnCrowd(folder: Folder)
	local rng = Random.new(77)
	for _, cityId in Config.CityOrder do
		local lanes = Config.Crowd.lanes[cityId]
		local origin = Config.Cities[cityId].origin
		for i = 1, Config.Crowd.perDistrict do
			local lane = lanes[((i - 1) % #lanes) + 1]
			local seed = rng:NextInteger(1, 1e6)
			task.spawn(crowdWalker, folder, Random.new(seed), origin, lane)
		end
	end
end

function NPCService.init()
	local folder = Instance.new("Folder")
	folder.Name = "NPCs"
	folder.Parent = workspace

	for _, def in Config.NPCs do
		task.spawn(function()
			local model = buildRig(def)
			if not model then
				return
			end
			model.Name = def.name
			local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
			humanoid.DisplayName = def.name
			humanoid.WalkSpeed = def.walkSpeed or 8
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			local animate = model:FindFirstChild("Animate")
			if animate then
				animate:Destroy()
			end
			addAccessory(model, def.accessory)

			model:SetAttribute("StationId", def.station)
			model:SetAttribute("NpcId", def.id)
			model:SetAttribute("DisplayName", def.name)
			model:PivotTo(CFrame.new(def.home + Vector3.new(0, 3, 0)))
			model.Parent = folder
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
			playAnimations(humanoid)
			local speech = speechBubble(model)
			StationService.make(model)
			wander(model, def, humanoid, root, speech)
		end)
	end
	spawnCrowd(folder)
end

return NPCService

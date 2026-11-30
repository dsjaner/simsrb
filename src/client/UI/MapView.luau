--[[
	MapView — the 🗺️ Mapa screen (button or M key).

	Draws a Metro Manila-style map of the city from Config: Manila Bay on the west,
	the three districts along EDSA, the MRT line, Ilog Pasig, and Laguna de Bay to the
	south-east. Shows the main places as pins, your house, and where you are now.
	Tap a district (or a pin) to read about it below the map.

	Everything comes from Config.MapBounds / MapAreas / DistrictBounds / MapPlaces,
	because with StreamingEnabled the client can't see far-away buildings.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Theme = require(script.Parent.Theme)

local create = Theme.create
local player = Players.LocalPlayer

local MapView = {}

local PANEL_W, MAP_W, MAP_H = 920, 896, 352
local PANEL_H = 52 + MAP_H + 132

local gui: ScreenGui
local overlay: Frame? = nil
local follow: RBXScriptConnection? = nil

local B = Config.MapBounds
local function toMap(x: number, z: number): UDim2
	local px = (x - B.minX) / (B.maxX - B.minX) * MAP_W
	local py = (B.maxZ - z) / (B.maxZ - B.minZ) * MAP_H
	return UDim2.fromOffset(px, py)
end
local function rectSize(minX, maxX, minZ, maxZ): UDim2
	return UDim2.fromOffset((maxX - minX) / (B.maxX - B.minX) * MAP_W, (maxZ - minZ) / (B.maxZ - B.minZ) * MAP_H)
end

local function districtAt(x: number): string?
	for id, d in Config.DistrictBounds do
		if x >= d.minX and x <= d.maxX then
			return id
		end
	end
	return nil
end

function MapView.close()
	if follow then
		follow:Disconnect()
		follow = nil
	end
	if overlay then
		overlay:Destroy()
		overlay = nil
	end
end

function MapView.isOpen(): boolean
	return overlay ~= nil
end

function MapView.open()
	MapView.close()
	local root = create("Frame", {
		Name = "MapView",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 40,
		Parent = gui,
	})
	overlay = root
	local panel = Theme.panel({
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 41,
		Parent = root,
	})
	local uiScale = create("UIScale", {})
	uiScale.Parent = panel
	local view = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min((view.X - 16) / PANEL_W, (view.Y - 16) / PANEL_H), 0.35, 1)

	local function label(props)
		props.ZIndex = props.ZIndex or 43
		return Theme.label(props)
	end

	label({
		Text = "🗺️ Mapa ng " .. Config.CityName,
		Font = Theme.fontTitle,
		TextSize = 22,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -150, 0, 30),
		Position = UDim2.fromOffset(12, 10),
		Parent = panel,
	})
	local close = Theme.button({
		Text = "Isara (M)",
		Size = UDim2.fromOffset(110, 32),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		ZIndex = 43,
		Parent = panel,
	})
	close.Activated:Connect(MapView.close)

	-- the map canvas: land first, then water, districts, roads, pins
	local map = create("Frame", {
		Name = "Map",
		BackgroundColor3 = Color3.fromRGB(196, 186, 150),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = UDim2.fromOffset(MAP_W, MAP_H),
		Position = UDim2.fromOffset(12, 48),
		ZIndex = 41,
		Parent = panel,
	}, { Theme.corner(10) })

	local water = Color3.fromRGB(70, 150, 200)
	local function area(a, color: Color3, z: number, transparency: number?)
		return create("Frame", {
			BackgroundColor3 = color,
			BackgroundTransparency = transparency or 0,
			BorderSizePixel = 0,
			Position = toMap(a.minX, a.maxZ),
			Size = rectSize(a.minX, a.maxX, a.minZ, a.maxZ),
			ZIndex = z,
			Parent = map,
		})
	end
	local function waterLabel(text: string, x: number, z: number, rotation: number?)
		label({
			Text = text,
			Font = Enum.Font.GothamMedium,
			TextSize = 14,
			TextColor3 = Color3.fromRGB(225, 240, 255),
			TextXAlignment = Enum.TextXAlignment.Center,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = toMap(x, z),
			Size = UDim2.fromOffset(160, 20),
			Rotation = rotation or 0,
			ZIndex = 44,
			Parent = map,
		})
	end

	local bay = Config.MapAreas.ManilaBay
	area(bay, water, 42)
	waterLabel("Manila Bay", (bay.minX + bay.maxX) / 2, -150, -90)
	local lake = Config.MapAreas.LagunaDeBay
	local lakeFrame = area(lake, water, 42)
	create("UICorner", { CornerRadius = UDim.new(0, 30) }).Parent = lakeFrame
	waterLabel("Laguna de Bay", (lake.minX + lake.maxX) / 2, (lake.minZ + lake.maxZ) / 2)

	-- districts (tap to read about them)
	local info: TextLabel
	local function showDistrict(id: string, highlight: string?)
		local city = Config.Cities[id]
		local names = {}
		for _, place in Config.MapPlaces do
			if place.district == id then
				table.insert(names, place.icon .. " " .. place.name)
			end
		end
		local home = if player:GetAttribute("District") == id then "  ·  🏠 Dito ka nakatira" else ""
		info.Text = string.format("%s %s · %s%s\n%s  Upa: %s/araw.\n%s%s",
			city.icon, city.name, city.kind, home, city.desc, Util.formatPesos(city.rent),
			if highlight then "📍 " .. highlight .. "\n" else "",
			table.concat(names, "   "))
	end
	for _, id in Config.CityOrder do
		local d = Config.DistrictBounds[id]
		local city = Config.Cities[id]
		local button = create("TextButton", {
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = city.color or Theme.bgLight,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			Position = toMap(d.minX, d.maxZ),
			Size = rectSize(d.minX, d.maxX, d.minZ, d.maxZ),
			ZIndex = 43,
			Parent = map,
		}, { Theme.corner(14) })
		label({
			Text = city.icon .. " " .. city.name:upper(),
			Font = Theme.fontTitle,
			TextSize = 18,
			TextColor3 = Color3.new(1, 1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, 22),
			Position = UDim2.fromOffset(0, 8),
			ZIndex = 45,
			Parent = button,
		})
		button.Activated:Connect(function()
			showDistrict(id)
		end)
	end

	-- Ilog Pasig, EDSA, MRT
	local river = Config.MapAreas.PasigRiver
	area({ minX = river.x - river.width / 2, maxX = river.x + river.width / 2, minZ = -300, maxZ = 300 }, water, 44)
	waterLabel("Ilog Pasig", river.x, 150, -90)
	local edsa = Config.MapAreas.EDSA
	local edsaLine = area({ minX = edsa.fromX, maxX = edsa.toX, minZ = edsa.z - 9, maxZ = edsa.z + 9 }, Color3.fromRGB(70, 70, 75), 46)
	edsaLine.Size = UDim2.new(edsaLine.Size.X, UDim.new(0, 6))
	label({
		Text = "EDSA",
		Font = Theme.fontBold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(40, 40, 45),
		Position = toMap(330, 30),
		Size = UDim2.fromOffset(60, 14),
		ZIndex = 47,
		Parent = map,
	})
	local mrt = Config.MapAreas.MRT
	local mrtLine = area({ minX = 245, maxX = 1400, minZ = mrt.z - 4, maxZ = mrt.z + 4 }, Color3.fromRGB(150, 70, 190), 46)
	mrtLine.Size = UDim2.new(mrtLine.Size.X, UDim.new(0, 3))
	label({
		Text = "MRT",
		Font = Theme.fontBold,
		TextSize = 12,
		TextColor3 = Color3.fromRGB(110, 40, 150),
		Position = toMap(1110, -50),
		Size = UDim2.fromOffset(40, 14),
		ZIndex = 47,
		Parent = map,
	})

	-- place pins
	local function pin(icon: string, x: number, z: number, size: number, onClick: (() -> ())?)
		local p = create("TextButton", {
			Text = icon,
			TextSize = size,
			Font = Theme.font,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = toMap(x, z),
			Size = UDim2.fromOffset(size + 6, size + 6),
			ZIndex = 48,
			Parent = map,
		})
		if onClick then
			p.Activated:Connect(onClick)
		end
		return p
	end
	for _, place in Config.MapPlaces do
		pin(place.icon, place.x, place.z, 15, function()
			showDistrict(place.district, place.icon .. " " .. place.name)
		end)
	end
	local homeX, homeZ = player:GetAttribute("HomeX"), player:GetAttribute("HomeZ")
	if homeX and homeZ then
		pin("🏠", homeX, homeZ, 20, function()
			showDistrict(districtAt(homeX) or "BaybayAlon", "🏠 Bahay mo")
		end)
	end
	local me = create("Frame", {
		BackgroundColor3 = Theme.red,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		ZIndex = 49,
		Parent = map,
	}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), Theme.stroke(Color3.new(1, 1, 1), 2) })
	label({
		Text = "Ikaw",
		Font = Theme.fontBold,
		TextSize = 12,
		TextColor3 = Theme.red,
		Position = UDim2.fromOffset(16, -4),
		Size = UDim2.fromOffset(40, 14),
		ZIndex = 49,
		Parent = me,
	})
	label({
		Text = "N ↑",
		Font = Theme.fontBold,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(60, 50, 40),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(40, 18),
		ZIndex = 49,
		Parent = map,
	})

	info = label({
		Text = "",
		TextSize = 13,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, -24, 0, 120),
		Position = UDim2.fromOffset(12, 48 + MAP_H + 8),
		Parent = panel,
	})

	local function myPosition(): Vector3?
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return hrp and hrp.Position
	end
	local start = myPosition()
	showDistrict((start and districtAt(start.X)) or player:GetAttribute("District") or "BaybayAlon")

	follow = RunService.RenderStepped:Connect(function()
		local pos = myPosition()
		me.Visible = pos ~= nil
		if pos then
			me.Position = toMap(math.clamp(pos.X, B.minX, B.maxX), math.clamp(pos.Z, B.minZ, B.maxZ))
		end
	end)
end

function MapView.toggle()
	if MapView.isOpen() then
		MapView.close()
	else
		MapView.open()
	end
end

function MapView.init(screenGui: ScreenGui)
	gui = screenGui
end

return MapView

--[[
	WorldBuilder — builds the world at server start: ONE city, Kalakhang Maynila
	(a Metro Manila-style map), with three districts along EDSA. The MRT runs above
	EDSA, the Pasig River crosses it, Manila Bay is to the west and Laguna de Bay to
	the south-east. Everyone can drive or walk anywhere.

	   Manila Bay | Maynila (x≈0) ══ EDSA ═╪═ Ilog Pasig ══ Makati (x≈800) ══ EDSA ══ Marikina (x≈1600)
	                                                                          Laguna de Bay ↘

	Positions of the main places are repeated in Config.MapPlaces for the 🗺️ map.

	Maynila close-up (top view, +X east, +Z north):

	              [Lot1]   [Lot2]   [Lot3]                [Simbahan]
	   beach  ─────────── ring road ───────────
	   & sea  │ Karinderya   Videoke            │
	  (bangka)│        Bantayog   Basketball    │── road ── Jeepney terminal
	          │ Sari-sari    Poso               │           Palengke
	           ─────────── ring road ───────────
	              [Lot4]   [Lot5]   [Lot6]            [Barangay Hall]
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local Util = require(ReplicatedStorage.Shared.Util)
local StationService = require(script.Parent.StationService)
local VehicleService = require(script.Parent.VehicleService)
local TrashService = require(script.Parent.TrashService)

local WorldBuilder = {}

local C = Color3.fromRGB
local V = Vector3.new
local CF = CFrame.new
local MAT = Enum.Material

local root: Folder
local world: Folder -- folder of the city currently being built
local currentCity = "BaybayAlon"

local function beginCity(cityId: string)
	currentCity = cityId
	world = Instance.new("Folder")
	world.Name = cityId
	world.Parent = root
end

local function part(props)
	props.Parent = props.Parent or world
	return Util.part(props)
end

-- Build a model, place it, and make it interactive if it's a station.
-- Every model remembers which city it's in (prices and pay depend on it).
local function place(id: string, cf: CFrame, ...): Model
	local model = Models.build(id, ...)
	model:PivotTo(cf)
	model:SetAttribute("City", currentCity)
	model.Parent = world
	if model:GetAttribute("StationId") then
		StationService.make(model)
	end
	return model
end

local function setupLighting()
	Lighting.Brightness = 2.4
	Lighting.Ambient = C(95, 85, 75)
	Lighting.OutdoorAmbient = C(150, 140, 125)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	Lighting.GeographicLatitude = 13 -- roughly the latitude of Bicol / Luzon

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.2
	atmosphere.Color = C(215, 200, 180)
	atmosphere.Decay = C(120, 110, 140)
	atmosphere.Glare = 0.4
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting

	local color = Instance.new("ColorCorrectionEffect")
	color.Saturation = 0.18
	color.Contrast = 0.06
	color.TintColor = C(255, 248, 235)
	color.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 1.6
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.06
	rays.Spread = 0.8
	rays.Parent = Lighting
end

local function buildGround()
	part({ Name = "Lupa", Size = V(460, 2, 600), CFrame = CF(80, -1, 0), Color = C(98, 160, 72), Material = MAT.Grass })
	-- beach & sea
	part({ Name = "Buhangin", Size = V(62, 1.6, 600), CFrame = CF(-131, -0.6, 0), Color = C(236, 214, 160), Material = MAT.Sand })
	local terrain = workspace.Terrain
	-- Manila Bay
	terrain:FillBlock(CF(-260, -10, -100), V(240, 4, 920), Enum.Material.Sand)
	terrain:FillBlock(CF(-260, -4, -100), V(240, 8, 920), Enum.Material.Water)
	terrain.WaterColor = C(40, 150, 170)
	terrain.WaterTransparency = 0.6
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
end

local function road(cf: CFrame, size: Vector3, dashedAlongZ: boolean)
	part({ Name = "Kalsada", Size = size, CFrame = cf, Color = C(60, 60, 64), Material = MAT.Asphalt })
	local length = if dashedAlongZ then size.Z else size.X
	local count = math.floor(length / 8)
	for i = 0, count - 1 do
		local offset = -length / 2 + 4 + i * 8
		local local_ = if dashedAlongZ then CF(0, size.Y / 2 + 0.01, offset) else CF(offset, size.Y / 2 + 0.01, 0)
		part({
			Size = if dashedAlongZ then V(0.4, 0.02, 4) else V(4, 0.02, 0.4),
			CFrame = cf * local_,
			Color = C(250, 220, 80),
			Material = MAT.SmoothPlastic,
			CanCollide = false,
		})
	end
end

local function buildRoads()
	road(CF(0, 0.1, 65), V(150, 0.2, 20), false)
	road(CF(0, 0.1, -65), V(150, 0.2, 20), false)
	road(CF(65, 0.1, 0), V(20, 0.2, 110), true)
	road(CF(-65, 0.1, 0), V(20, 0.2, 110), true)
	road(CF(112.5, 0.1, 0), V(75, 0.2, 20), false)
	-- dirt paths from each lot's gate to the ring road
	for _, x in { -60, 0, 60 } do
		for _, z in { 81, -81 } do
			part({ Size = V(6, 0.1, 12), CFrame = CF(x, 0.05, z), Color = C(150, 120, 85), Material = MAT.Ground })
		end
	end
end

local function buildPlaza()
	part({ Name = "Plaza", Size = V(110, 0.3, 110), CFrame = CF(0, 0.15, 0), Color = C(205, 198, 185), Material = MAT.Pavement })
	local top = 0.3
	local centre = V(0, top, 0)

	-- Basketball court (full court, two rings)
	part({ Name = "Court", Size = V(26, 0.05, 46), CFrame = CF(24, top + 0.025, 0), Color = C(196, 92, 58), Material = MAT.SmoothPlastic })
	for _, spec in {
		{ V(26, 0.06, 0.3), CF(24, top + 0.03, 23) },
		{ V(26, 0.06, 0.3), CF(24, top + 0.03, -23) },
		{ V(0.3, 0.06, 46), CF(11, top + 0.03, 0) },
		{ V(0.3, 0.06, 46), CF(37, top + 0.03, 0) },
		{ V(26, 0.06, 0.3), CF(24, top + 0.03, 0) },
	} do
		part({ Size = spec[1], CFrame = spec[2], Color = C(250, 250, 250), Material = MAT.SmoothPlastic, CanCollide = false })
	end
	place("BasketballRing", Util.facing(V(24, top, -24), V(24, top, 0)))
	place("BasketballRing", Util.facing(V(24, top, 24), V(24, top, 0)))

	-- Stores
	place("SariSari", Util.facing(V(-38, top, -36), centre))
	place("Karinderya", Util.facing(V(-38, top, 36), centre))

	-- Videoke pavilion with monobloc chairs
	place("Pavilion", CF(-12, top, 40), 16, 12)
	place("Videoke", Util.facing(V(-12, top + 0.4, 44), V(-12, top, 0)))
	for i, x in { -17, -14, -10, -7 } do
		local chair = place("Monobloc", Util.facing(V(x, top + 0.4, 36), V(-12, top, 44)) * CFrame.Angles(0, math.pi, 0),
			if i % 2 == 0 then C(240, 70, 70) else Models.Palette.white)
		chair.Name = "Monobloc"
	end

	-- Bantayog (monument) at the heart of the plaza, with benches
	place("Bantayog", CF(-14, top, 0))
	for _, spec in { { -14, -12, 0 }, { -14, 12, math.pi }, { -27, 0, math.pi / 2 } } do
		place("Bench", CF(spec[1], top, spec[2]) * CFrame.Angles(0, spec[3], 0))
	end

	place("Poso", Util.facing(V(-20, top, -18), centre))

	-- Street lamps & banderitas
	local corners = { V(-52, top, -52), V(52, top, -52), V(52, top, 52), V(-52, top, 52) }
	local tops = {}
	for i, pos in corners do
		local lamp = place("StreetLamp", Util.facing(pos, centre))
		tops[i] = (lamp:FindFirstChild("Top") :: BasePart).Position
	end
	for _, pos in { V(0, top, -52), V(0, top, 52), V(-52, top, 0), V(52, top, 0) } do
		place("StreetLamp", Util.facing(pos, centre))
	end
	local seed = 1
	local function flags(a: Vector3, b: Vector3, sag: number)
		local m = Models.build("Banderitas", a, b, sag, seed)
		seed += 1
		m.Parent = world
	end
	flags(tops[1], tops[3], 5)
	flags(tops[2], tops[4], 5)
	for i = 1, 4 do
		flags(tops[i], tops[(i % 4) + 1], 3)
	end

	-- Coconut trees around the plaza edge
	local rng = Random.new(42)
	local keepOut = { V(-38, top, -36), V(-38, top, 36), V(-12, top, 40), V(24, top, 24), V(24, top, -24) }
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local pos = V(math.cos(a) * 49, top, math.sin(a) * 49)
		local clear = true
		for _, spot in keepOut do
			if (pos - spot).Magnitude < 15 then
				clear = false
			end
		end
		if clear then
			place("CoconutTree", CF(pos), rng:NextInteger(1, 9999))
		end
	end
end

local function buildEastSide()
	-- Jeepney terminal
	place("Shed", Util.facing(V(115, 0.2, 16), V(115, 0.2, 0)))
	place("Jeepney", CF(112, 0.2, 5) * CFrame.Angles(0, math.pi / 2, 0), "QUIAPO - DIVISORIA")
	place("Jeepney", CF(138, 0.2, 5) * CFrame.Angles(0, math.pi / 2, 0), "CUBAO - QUIAPO")

	-- Palengke (wet & dry market)
	part({ Size = V(42, 0.2, 18), CFrame = CF(115, 0.1, -30), Color = C(170, 165, 155), Material = MAT.Concrete })
	for i, x in { 102, 115, 128 } do
		place("Palengke", CF(x, 0.2, -28), i)
	end
	local signPost = part({ Size = V(16, 2.4, 0.4), CFrame = CF(115, 10.5, -19), Color = C(30, 110, 60) })
	Util.surfaceText(signPost, Enum.NormalId.Back, "PALENGKE NG MAYNILA", C(255, 240, 200))
	for _, x in { 108, 122 } do
		part({ Size = V(0.4, 10, 0.4), CFrame = CF(x, 5.2, -19), Color = Models.Palette.metal, Material = MAT.Metal })
	end

	-- Simbahan facing the road
	place("Simbahan", Util.facing(V(126, 0, 52), V(126, 0, 0)))

	-- Barangay hall
	place("Building", Util.facing(V(125, 0.2, -88), V(125, 0.2, 0)), 30, 18, 12, C(235, 225, 200), "BARANGAY HALL", "BarangayHall")

	for _, pos in { V(90, 0.2, 18), V(90, 0.2, -18), V(140, 0.2, 18), V(140, 0.2, -18) } do
		place("StreetLamp", Util.facing(pos, V(pos.X, 0.2, 0)))
	end
end

local function buildBeach()
	local rng = Random.new(7)
	for i = 0, 13 do
		local z = -130 + i * 20 + rng:NextNumber(-5, 5)
		local x = rng:NextNumber(-150, -110)
		place("CoconutTree", CF(x, 0.2, z), rng:NextInteger(1, 9999))
	end
	place("Pavilion", CF(-125, 0.2, 40), 12, 10)
	place("Bangka", CF(-172, -0.4, 10) * CFrame.Angles(0, 0.3, 0))
	place("Bangka", CF(-180, -0.4, -22) * CFrame.Angles(0, -0.2, 0))
	place("Bangka", CF(-168, -0.4, -55) * CFrame.Angles(0, 0.1, 0))
end

local function buildSpawn()
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Plaza Spawn"
	spawn.Size = V(8, 0.4, 8)
	spawn.CFrame = CF(-2, 0.5, -22)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Models.Palette.flagYellow
	spawn.Material = MAT.SmoothPlastic
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = world
end


--------------------------------------------------------------------------
-- Shared helpers for the avenue between districts
--------------------------------------------------------------------------
local function strip(a: Vector3, b: Vector3, width: number, thickness: number, color: Color3, material: Enum.Material, name: string?)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	return part({
		Name = name,
		Size = V(width, thickness, len + 0.5),
		CFrame = CFrame.lookAt(mid, b) * CF(0, -thickness / 2, 0),
		Color = color,
		Material = material,
	})
end

local function disc(p: Vector3, diameter: number, thickness: number, color: Color3, material: Enum.Material)
	part({
		Shape = Enum.PartType.Cylinder,
		Size = V(thickness, diameter, diameter),
		CFrame = CF(p - V(0, thickness / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material,
	})
end

-- Road surface (top at the given points), dashed centre line, and a wide strip of ground under it.
local function roadPath(points: { Vector3 }, width: number, groundWidth: number, groundColor: Color3)
	local asphalt = C(60, 60, 64)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		strip(a - V(0, 0.2, 0), b - V(0, 0.2, 0), groundWidth, 2, groundColor, MAT.Grass)
		strip(a, b, width, 0.2, asphalt, MAT.Asphalt, "Kalsada")
		local len = (b - a).Magnitude
		local frame = CFrame.lookAt(a, b)
		for d = 6, len - 6, 14 do
			part({ Size = V(0.4, 0.02, 5), CFrame = frame * CF(0, 0.01, -d), Color = C(250, 220, 80), Material = MAT.SmoothPlastic, CanCollide = false })
		end
		if i > 1 then
			disc(a - V(0, 0.2, 0), groundWidth, 2, groundColor, MAT.Grass)
			disc(a, width, 0.2, asphalt, MAT.Asphalt)
		end
	end
end

-- Welcome arch over the road, facing +X or -X travellers.
local function arch(pos: Vector3, text: string, color: Color3)
	for _, z in { -14, 14 } do
		part({ Size = V(2.5, 14, 2.5), CFrame = CF(pos + V(0, 7, z)), Color = color, Material = MAT.Concrete })
	end
	local beam = part({ Size = V(2, 4, 31), CFrame = CF(pos + V(0, 15, 0)), Color = color, Material = MAT.Concrete })
	Util.surfaceText(beam, Enum.NormalId.Left, text, C(255, 245, 220))
	Util.surfaceText(beam, Enum.NormalId.Right, text, C(255, 245, 220))
end

local function facingRoad(pos: Vector3, roadZ: number): CFrame
	return Util.facing(pos, V(pos.X, pos.Y, roadZ))
end

--------------------------------------------------------------------------
-- Baybay Alon additions: jobs, jeep stop, pier
--------------------------------------------------------------------------
local function jeepStop(cf: CFrame, text: string)
	local stop = place("JeepStop", cf, text)
	VehicleService.addStop(currentCity, stop:GetPivot())
	return stop
end

local function buildBaybayExtras()
	jeepStop(facingRoad(V(195, 0.2, 20), 0), "SAKAYAN NG JEEP · MAYNILA")
	place("Building", facingRoad(V(230, 0.2, 32), 0), 14, 10, 7, C(255, 220, 120), "PADALA CENTER", "PadalaCenter")
	place("Building", Util.facing(V(112, 0.2, -62), V(112, 0.2, 0)), 18, 12, 8, C(220, 230, 240), "PESO OFFICE", "PESO")
	place("Building", facingRoad(V(95, 0.2, 32), 0), 16, 12, 7, C(245, 245, 245), "RURAL HEALTH UNIT", "RHU")
	place("Building", facingRoad(V(145, 0.2, 30), 0), 18, 12, 8, C(250, 230, 150), "PAARALANG ELEMENTARYA NG MAYNILA", "Paaralan")
	place("ConstructionSite", facingRoad(V(170, 0.2, -40), 0))
	place("Palayan", facingRoad(V(225, 0.2, -45), 0), 11)
	place("Kalabaw", CF(240, 0.2, -66) * CFrame.Angles(0, 0.8, 0))
	place("Pantalan", CF(-150, 0.2, -90) * CFrame.Angles(0, math.pi / 2, 0))
	arch(V(260, 0.2, 0), "LUNGSOD NG MAYNILA", C(40, 110, 170))
end

--------------------------------------------------------------------------
-- Dakila Avenue: the stretches of road and open land between districts
--------------------------------------------------------------------------
local AVENUE_GAPS = {
	{ from = 150, to = 565, groundFrom = 310 }, -- Maynila → Makati (crosses the Pasig)
	{ from = 1035, to = 1365, groundFrom = 1035 }, -- Makati → Marikina
}
local RIVER = Config.MapAreas.PasigRiver
local MRT_Z = Config.MapAreas.MRT.z
local MRT_Y = 26

local BILLBOARDS = {
	"BAWAL UMIHI DITO",
	"BAWAL TUMAWID · NAKAMAMATAY",
	"SALE! 50% OFF SA METRO MALL",
	"WALANG PASOK BUKAS? ABANGAN!",
	"MAG-INGAT SA PAGMAMANEHO",
	"IPON MUNA BAGO LUHO",
}

local function billboard(pos: Vector3, text: string, color: Color3)
	for _, dx in { -7, 7 } do
		part({ Size = V(0.8, 16, 0.8), CFrame = CF(pos + V(dx, 8, 0)), Color = Models.Palette.metal, Material = MAT.Metal })
	end
	local board = part({ Size = V(22, 8, 0.6), CFrame = CF(pos + V(0, 19, 0)), Color = color, Material = MAT.SmoothPlastic })
	-- readable from both directions of traffic
	Util.surfaceText(board, Enum.NormalId.Front, text, C(255, 255, 255))
	Util.surfaceText(board, Enum.NormalId.Back, text, C(255, 255, 255))
end

-- MRT: an elevated line on concrete pillars above EDSA, with a parked train.
local function buildMRT()
	local fromX, toX = 245, 1400
	local len = toX - fromX
	local midX = (fromX + toX) / 2
	local concrete = C(185, 180, 170)
	part({ Name = "MRT", Size = V(len, 2, 14), CFrame = CF(midX, MRT_Y, MRT_Z), Color = concrete, Material = MAT.Concrete })
	for _, dz in { -4.5, 4.5 } do
		part({ Size = V(len, 0.4, 0.4), CFrame = CF(midX, MRT_Y + 1.2, MRT_Z + dz - 1.5), Color = Models.Palette.metal, Material = MAT.Metal, CanCollide = false })
		part({ Size = V(len, 0.4, 0.4), CFrame = CF(midX, MRT_Y + 1.2, MRT_Z + dz + 1.5), Color = Models.Palette.metal, Material = MAT.Metal, CanCollide = false })
	end
	-- pillars only where the ground is free (gaps, plus clear spots in Makati)
	local pillars = { 600, 735, 865, 1030 }
	for x = 260, 555, 40 do
		if math.abs(x - RIVER.x) > RIVER.width / 2 + 4 then
			table.insert(pillars, x)
		end
	end
	for x = 1045, 1360, 40 do
		table.insert(pillars, x)
	end
	for _, x in pillars do
		part({ Size = V(3, MRT_Y - 1, 3), CFrame = CF(x, (MRT_Y - 1) / 2, MRT_Z), Color = concrete, Material = MAT.Concrete })
		part({ Size = V(3, 2, 14), CFrame = CF(x, MRT_Y - 2, MRT_Z), Color = concrete, Material = MAT.Concrete })
	end
	-- stations (roofed platforms) at each district's edge
	for _, spec in { { 270, "MRT · MAYNILA" }, { 590, "MRT · MAKATI" }, { 1010, "MRT · AYALA" }, { 1385, "MRT · MARIKINA" } } do
		local x = spec[1]
		part({ Size = V(40, 1, 22), CFrame = CF(x, MRT_Y + 0.5, MRT_Z), Color = C(160, 160, 160), Material = MAT.Concrete })
		part({ Size = V(42, 0.6, 24), CFrame = CF(x, MRT_Y + 9, MRT_Z), Color = C(40, 90, 160), Material = MAT.CorrodedMetal })
		local sign = part({ Size = V(16, 2.4, 0.4), CFrame = CF(x, MRT_Y + 7, MRT_Z + 12.2), Color = C(30, 30, 30) })
		Util.surfaceText(sign, Enum.NormalId.Front, spec[2], C(255, 210, 60))
		Util.surfaceText(sign, Enum.NormalId.Back, spec[2], C(255, 210, 60))
	end
	-- a parked 3-car train
	for i = 0, 2 do
		local x = 470 + i * 21
		local car = part({ Size = V(20, 7, 8), CFrame = CF(x, MRT_Y + 5, MRT_Z - 3), Color = C(235, 235, 240), Material = MAT.SmoothPlastic })
		part({ Size = V(20.1, 1.2, 8.1), CFrame = CF(x, MRT_Y + 3, MRT_Z - 3), Color = C(30, 80, 170), Material = MAT.SmoothPlastic, CanCollide = false })
		part({ Size = V(16, 2, 8.2), CFrame = CF(x, MRT_Y + 6, MRT_Z - 3), Color = C(120, 170, 200), Material = MAT.Glass, Transparency = 0.4, CanCollide = false })
		car.Name = "MRTTren"
	end
end

-- Ilog Pasig: a river crossing EDSA between Maynila and Makati, with a bridge.
local function buildRiver()
	local terrain = workspace.Terrain
	terrain:FillBlock(CF(RIVER.x, -9, 0), V(RIVER.width, 4, 600), Enum.Material.Mud)
	terrain:FillBlock(CF(RIVER.x, -4, 0), V(RIVER.width, 7, 600), Enum.Material.Water)
	for _, z in { -12, 12 } do
		part({ Size = V(RIVER.width + 10, 2.5, 1), CFrame = CF(RIVER.x, 1.45, z), Color = C(200, 195, 185), Material = MAT.Concrete })
	end
	part({ Size = V(RIVER.width + 10, 6, 24), CFrame = CF(RIVER.x, -2.8, 0), Color = C(170, 165, 155), Material = MAT.Concrete })
	local sign = part({ Size = V(14, 2.4, 0.4), CFrame = CF(RIVER.x, 4.5, 12.6), Color = C(20, 90, 60) })
	Util.surfaceText(sign, Enum.NormalId.Front, "ILOG PASIG", C(255, 255, 255))
	Util.surfaceText(sign, Enum.NormalId.Back, "ILOG PASIG", C(255, 255, 255))
end

local function buildAvenue()
	local grass = C(98, 160, 72)
	local rng = Random.new(5)
	for _, gap in AVENUE_GAPS do
		-- ground, leaving a channel for the river
		local a, b = gap.groundFrom, gap.to
		local riverL, riverR = RIVER.x - RIVER.width / 2, RIVER.x + RIVER.width / 2
		local pieces = if a < riverL and b > riverR then { { a, riverL }, { riverR, b } } else { { a, b } }
		for _, piece in pieces do
			local len = piece[2] - piece[1]
			part({ Name = "Lupa", Size = V(len, 2, 600), CFrame = CF((piece[1] + piece[2]) / 2, -1, 0), Color = grass, Material = MAT.Grass })
		end
		roadPath({ V(gap.from, 0.2, 0), V(gap.to, 0.2, 0) }, 26, 30, C(150, 150, 145))
		for x = gap.from + 40, gap.to - 30, 60 do
			if math.abs(x - RIVER.x) > RIVER.width then
				place("StreetLamp", facingRoad(V(x, 0.2, if (x // 60) % 2 == 0 then 16 else -16), 0))
			end
		end
		-- Ortigas/Mandaluyong-style towers along EDSA
		for x = gap.from + 70, gap.to - 50, 90 do
			if math.abs(x - RIVER.x) > RIVER.width + 20 then
				local sz = if rng:NextNumber() < 0.5 then -1 else 1
				place("Tower", facingRoad(V(x, 0.2, sz * rng:NextNumber(110, 220)), 0), rng:NextInteger(20, 30), rng:NextInteger(18, 26), rng:NextInteger(8, 24),
					Color3.fromHSV(rng:NextNumber(0.5, 0.65), rng:NextNumber(0.05, 0.25), rng:NextNumber(0.55, 0.85)))
			end
		end
	end
	local colors = { C(206, 17, 38), C(0, 56, 168), C(230, 140, 20), C(40, 150, 80), C(120, 60, 160), C(30, 30, 30) }
	for i, x in { 340, 520, 1080, 1180, 1280, 380 } do
		billboard(V(x, 0.2, if i % 2 == 0 then 44 else 60), BILLBOARDS[i], colors[i])
	end
	buildRiver()
	buildMRT()

	-- Laguna de Bay to the south-east, and the Sierra Madre on the eastern horizon
	local lake = Config.MapAreas.LagunaDeBay
	local terrain = workspace.Terrain
	local cx, cz = (lake.minX + lake.maxX) / 2, (lake.minZ + lake.maxZ) / 2
	local size = V(lake.maxX - lake.minX, 0, lake.maxZ - lake.minZ)
	terrain:FillBlock(CF(cx, -10, cz), V(size.X, 4, size.Z), Enum.Material.Sand)
	terrain:FillBlock(CF(cx, -4, cz), V(size.X, 8, size.Z), Enum.Material.Water)
	place("Bundok", CF(2060, 0, 0), V(240, 130, 640), C(70, 130, 65))
end

--------------------------------------------------------------------------
-- Makati (CBD)
--------------------------------------------------------------------------
-- Car on display at the Casa: a real car model, but anchored.
local function displayCar(cf: CFrame, carId: string)
	local def = Config.Cars[carId]
	local car = Models.build("Car", def.style, def.color, "FOR SALE")
	car:PivotTo(cf)
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Constraint") then
			d:Destroy()
		end
	end
	car.Parent = world
end

local function buildMetro()
	local O = Config.Cities.Sentro.origin
	local function at(x, y, z)
		return O + V(x, y, z)
	end
	part({ Name = "Semento", Size = V(470, 2, 600), CFrame = CF(at(0, -1, 0)), Color = C(150, 150, 145), Material = MAT.Pavement })
	road(CF(at(0, 0.1, 0)), V(470, 0.2, 24), false)
	arch(at(-232, 0, 0), "MALIGAYANG PAGDATING SA MAKATI", C(170, 40, 50))

	jeepStop(facingRoad(at(-205, 0.2, -20), O.Z), "SAKAYAN NG JEEP · MAKATI")

	-- adulting errands: LTO, Government Center, Padala, City Hall, Casa
	place("Building", facingRoad(at(-90, 0.2, 48), O.Z), 20, 14, 9, C(230, 235, 245), "LTO", "LTO")
	place("Building", facingRoad(at(72, 0.2, 48), O.Z), 22, 16, 10, C(240, 230, 210), "GOVERNMENT CENTER · SSS · PHILHEALTH · PAG-IBIG · BIR", "GovCenter")
	place("Building", facingRoad(at(-95, 0.2, -45), O.Z), 14, 10, 7, C(255, 220, 120), "PADALA CENTER", "PadalaCenter")
	place("Building", facingRoad(at(215, 0.2, -48), O.Z), 16, 14, 10, C(235, 225, 200), "CITY HALL", "BarangayHall")
	place("Building", facingRoad(at(200, 0.2, 55), O.Z), 26, 18, 9, C(250, 250, 250), "CASA · DAKILA MOTORS", "Casa")
	displayCar(CF(at(186, 0.2, 34)) * CFrame.Angles(0, math.rad(35), 0), "OwnerJeep")
	displayCar(CF(at(214, 0.2, 34)) * CFrame.Angles(0, math.rad(-35), 0), "SUV")

	-- north side (face the avenue)
	place("Building", facingRoad(at(-150, 0.2, 48), O.Z), 30, 20, 16, C(245, 245, 245), "OSPITAL NG LUNGSOD", "Ospital")
	place("Building", facingRoad(at(-30, 0.2, 48), O.Z), 26, 22, 14, C(230, 200, 160), "METRO MALL")
	place("Tower", facingRoad(at(30, 0.2, 48), O.Z), 24, 20, 12, C(90, 100, 120), "BPO", "DAKILATECH SOLUTIONS")
	place("Building", facingRoad(at(120, 0.2, 48), O.Z), 36, 22, 14, C(200, 170, 130), "PAMANTASAN NG LUNGSOD · NIGHT SCHOOL", "Pamantasan")
	-- south side
	place("Building", facingRoad(at(-150, 0.2, -48), O.Z), 20, 14, 9, C(220, 230, 240), "PESO OFFICE", "PESO")
	place("ConstructionSite", facingRoad(at(-30, 0.2, -48), O.Z))
	place("Palengke", facingRoad(at(30, 0.2, -40), O.Z), 7)
	place("SariSari", facingRoad(at(100, 0.2, -45), O.Z))
	place("Karinderya", facingRoad(at(168, 0.2, -42), O.Z))
	place("Jeepney", CF(at(-100, 0.2, -18)) * CFrame.Angles(0, math.pi / 2, 0), "AYALA - GUADALUPE")

	-- skyline
	local rng = Random.new(21)
	for _, spot in { { -200, 120 }, { 200, 120 }, { -200, -120 }, { 200, -120 }, { -120, 205 }, { 0, 215 }, { 120, 205 }, { -120, -205 }, { 0, -215 }, { 120, -205 } } do
		local pos = at(spot[1], 0.2, spot[2])
		place("Tower", facingRoad(pos, O.Z), rng:NextInteger(20, 30), rng:NextInteger(18, 26), rng:NextInteger(8, 22),
			Color3.fromHSV(rng:NextNumber(0.5, 0.65), rng:NextNumber(0.05, 0.25), rng:NextNumber(0.55, 0.85)))
	end
	for x = -180, 180, 60 do
		for _, z in { -14, 14 } do
			place("StreetLamp", facingRoad(at(x + (if z > 0 then 30 else 0), 0.2, z), O.Z))
		end
	end
end

--------------------------------------------------------------------------
-- Marikina (riverside, with farmland at the city's edge)
--------------------------------------------------------------------------
local function buildBukid()
	local O = Config.Cities.SanBukid.origin
	local function at(x, y, z)
		return O + V(x, y, z)
	end
	part({ Name = "Lupa", Size = V(470, 2, 600), CFrame = CF(at(0, -1, 0)), Color = C(104, 165, 70), Material = MAT.Grass })
	road(CF(at(0, 0.1, 0)), V(470, 0.2, 16), false)
	arch(at(-232, 0, 0), "MALIGAYANG PAGDATING SA MARIKINA", C(60, 120, 60))
	jeepStop(facingRoad(at(-205, 0.2, -20), O.Z), "SAKAYAN NG JEEP · MARIKINA")
	place("Building", facingRoad(at(-100, 0.2, 45), O.Z), 16, 12, 8, C(235, 225, 200), "BARANGAY HALL", "BarangayHall")

	-- north side
	place("Simbahan", facingRoad(at(-160, 0, 40), O.Z))
	place("Building", facingRoad(at(-40, 0.2, 45), O.Z), 16, 12, 7, C(245, 245, 245), "RURAL HEALTH UNIT", "RHU")
	place("Building", facingRoad(at(30, 0.2, 48), O.Z), 26, 16, 8, C(250, 230, 150), "PAARALANG ELEMENTARYA NG MARIKINA", "Paaralan")
	place("Building", facingRoad(at(120, 0.2, 45), O.Z), 16, 12, 7, C(220, 230, 240), "PESO OFFICE", "PESO")
	place("SariSari", facingRoad(at(180, 0.2, 42), O.Z))
	-- south side: rice fields and work
	for i, x in { -150, -110, 110, 150 } do
		place("Palayan", facingRoad(at(x, 0.2, -50), O.Z), 30 + i)
	end
	place("Palengke", facingRoad(at(-25, 0.2, -42), O.Z), 3)
	place("ConstructionSite", facingRoad(at(35, 0.2, -50), O.Z))
	place("Jeepney", CF(at(-80, 0.2, 12)) * CFrame.Angles(0, math.pi / 2, 0), "MARIKINA - CUBAO")
	place("Kalabaw", CF(at(-130, 0, -76)) * CFrame.Angles(0, 0.4, 0))
	place("Kalabaw", CF(at(125, 0, -78)) * CFrame.Angles(0, -1.1, 0))

	local rng = Random.new(33)
	for _ = 1, 14 do
		local x, z = rng:NextNumber(-220, 220), rng:NextNumber(-280, 280)
		local nearStreet = false
		for _, sz in { 110, 190 } do
			if math.abs(math.abs(z) - sz) < 14 then
				nearStreet = true
			end
		end
		if (math.abs(z) > 150 or math.abs(x) > 200) and not nearStreet then
			place("CoconutTree", CF(at(x, 0, z)), rng:NextInteger(1, 9999))
		end
	end
	-- hills on the horizon, just past the edge of the district
	for _, spot in { { -150, 390 }, { 120, 400 }, { -60, -400 }, { 170, -390 } } do
		place("Bundok", CF(at(spot[1], 0, spot[2])), V(300, 140, 200), C(60, 125, 60))
	end
	local tops = {}
	for i, x in { -40, 40 } do
		local lamp = place("StreetLamp", facingRoad(at(x, 0.2, if i == 1 then -11 else 11), O.Z))
		tops[i] = (lamp:FindFirstChild("Top") :: BasePart).Position
	end
	local flags = Models.build("Banderitas", tops[1], tops[2], 3, 77)
	flags.Parent = world
end


--------------------------------------------------------------------------
-- Siksikan: dense city blocks, side streets, street clutter and trash spots.
-- Runs after everything else is built. It looks at every part already in the
-- world (and the house lots) and only fills empty ground, so it never builds on
-- top of a landmark. Same seed every time, so the city looks the same each server.
--------------------------------------------------------------------------
local GRID = 32
local blocked: { [number]: { { number } } } = {}

local function gridKey(cx: number, cz: number): number
	return (cx + 1000) * 4096 + (cz + 1000)
end

local function addRect(minX, maxX, minZ, maxZ)
	local rect = { minX, maxX, minZ, maxZ }
	for cx = math.floor(minX / GRID), math.floor(maxX / GRID) do
		for cz = math.floor(minZ / GRID), math.floor(maxZ / GRID) do
			local key = gridKey(cx, cz)
			blocked[key] = blocked[key] or {}
			table.insert(blocked[key], rect)
		end
	end
end

local function isFree(minX, maxX, minZ, maxZ): boolean
	for cx = math.floor(minX / GRID), math.floor(maxX / GRID) do
		for cz = math.floor(minZ / GRID), math.floor(maxZ / GRID) do
			for _, r in blocked[gridKey(cx, cz)] or {} do
				if minX < r[2] and maxX > r[1] and minZ < r[4] and maxZ > r[3] then
					return false
				end
			end
		end
	end
	return true
end

-- Everything already standing (taller than a curb) blocks building there.
local function indexWorld()
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local cf, h = d.CFrame, d.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local ex = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
			local ey = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z
			local ez = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
			if cf.Y + ey > 1.2 and cf.Y - ey < 45 then
				addRect(cf.X - ex, cf.X + ex, cf.Z - ez, cf.Z + ez)
			end
		end
	end
	-- keep the ground in front of every station (job sites, offices, stores) clear
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("StationId") then
			local cf, size = m:GetBoundingBox()
			local hx, hz = size.X / 2, size.Z / 2
			local r = cf.RightVector
			local ex = math.abs(r.X) * hx + math.abs(r.Z) * hz
			local ez = math.abs(r.Z) * hx + math.abs(r.X) * hz
			local minX, maxX, minZ, maxZ = cf.X - ex, cf.X + ex, cf.Z - ez, cf.Z + ez
			local front = -m:GetPivot().LookVector
			if math.abs(front.Z) >= math.abs(front.X) then
				if front.Z > 0 then maxZ += 14 else minZ -= 14 end
			else
				if front.X > 0 then maxX += 14 else minX -= 14 end
			end
			addRect(minX, maxX, minZ, maxZ)
		end
	end
	-- house lots (built later by LotService) and the Pasig river
	for _, cityId in Config.CityOrder do
		local ox = Config.Cities[cityId].origin.X
		addRect(ox - 95, ox + 95, 78, 152)
		addRect(ox - 95, ox + 95, -152, -78)
	end
	local river = Config.MapAreas.PasigRiver
	addRect(river.x - river.width / 2 - 6, river.x + river.width / 2 + 6, -300, 300)
end

local SIGNS = {
	BaybayAlon = { "BOTIKA", "PANADERIA", "BIGASAN", "VULCANIZING", "LOMIHAN", "COMPUTER SHOP", "LAUNDRY SHOP",
		"WATER REFILLING STATION", "SANGLAAN", "TAHIAN", "PARLOR", "HARDWARE", "MILK TEA", "KAINAN", "PISONET", "UKAY-UKAY" },
	Sentro = { "MINI-MART 24/7", "KAPEHAN", "MILK TEA", "BOTIKA", "SALON", "BANGKO", "FAST FOOD", "PHOTOCOPY", "REMITTANCE", "GADGET SHOP" },
	SanBukid = { "SAPATOS NG MARIKINA", "SAPATERO", "BIGASAN", "PANADERIA", "BOTIKA", "KAKANIN", "HARDWARE", "VULCANIZING", "LAUNDRY SHOP", "TINDAHAN" },
	Avenue = { "MOTEL", "VULCANIZING", "KAINAN", "BOTIKA", "MINI-MART 24/7", "AUTO SUPPLY", "BIGASAN", "PAWNSHOP" },
}
-- chances of each kind of building, per area
local MIX = {
	BaybayAlon = { shop = 0.45, apartment = 0.5, tower = 0.05 },
	Sentro = { shop = 0.15, apartment = 0.25, tower = 0.6 },
	SanBukid = { shop = 0.4, apartment = 0.55, tower = 0.05 },
	Avenue = { shop = 0.35, apartment = 0.35, tower = 0.3 },
}
local CLUTTER = { "Gulong", "Sako", "Kahon", "LPG", "Paso", "Basurahan", "Kariton", "Paso", "Kahon" }

local function pastel(rng: Random): Color3
	return Color3.fromHSV(rng:NextNumber(), rng:NextNumber(0.2, 0.45), rng:NextNumber(0.78, 0.95))
end

local fillFolder: Folder

-- A row of buildings between x0 and x1. frontZ is the sidewalk edge; dir = +1 means the
-- buildings sit north of it (facing south, toward the street), -1 means south of it.
local function fillRow(area: string, x0: number, x1: number, frontZ: number, dir: number, rng: Random, trashArea: string)
	local mix = MIX[area]
	local x = x0
	local sinceAlley = 0
	while x < x1 - 8 do
		local roll = rng:NextNumber()
		local kind = if roll < mix.shop then "shop" elseif roll < mix.shop + mix.apartment then "apartment" else "tower"
		local w = if kind == "shop" then rng:NextInteger(9, 13) elseif kind == "apartment" then rng:NextInteger(13, 20) else rng:NextInteger(16, 24)
		local d = if kind == "tower" then rng:NextInteger(16, 22) else rng:NextInteger(11, 16)
		if x + w > x1 then
			break
		end
		local cx = x + w / 2
		local cz = frontZ + dir * d / 2
		local minZ, maxZ = math.min(frontZ, frontZ + dir * d), math.max(frontZ, frontZ + dir * d)
		if isFree(x - 0.5, x + w + 0.5, minZ, maxZ) then
			local pos = V(cx, 0.2, cz)
			local cf = Util.facing(pos, V(cx, 0.2, frontZ - dir * 10))
			local model
			if kind == "shop" then
				local signs = SIGNS[area]
				model = Models.build("Shophouse", w, d, rng:NextInteger(2, 3), pastel(rng), signs[rng:NextInteger(1, #signs)],
					Color3.fromHSV(rng:NextNumber(), 0.75, 0.8), rng:NextInteger(1, 99999))
			elseif kind == "apartment" then
				local floors = if area == "SanBukid" then rng:NextInteger(2, 3) elseif area == "Sentro" then rng:NextInteger(4, 7) else rng:NextInteger(2, 5)
				model = Models.build("Apartment", w, d, floors, pastel(rng), rng:NextInteger(1, 99999))
			else
				local floors = if area == "Sentro" then rng:NextInteger(10, 26) else rng:NextInteger(6, 14)
				model = Models.build("Tower", w, d, floors,
					Color3.fromHSV(rng:NextNumber(0.5, 0.65), rng:NextNumber(0.05, 0.25), rng:NextNumber(0.55, 0.85)))
			end
			model:PivotTo(cf)
			model.Parent = fillFolder
			addRect(x, x + w, minZ, maxZ)
			-- a bit of street life in front
			if rng:NextNumber() < 0.35 then
				local px = cx + rng:NextNumber(-w / 2 + 1.5, w / 2 - 1.5)
				local pz = frontZ - dir * 2.2
				if isFree(px - 1.5, px + 1.5, pz - 1.5, pz + 1.5) then
					local clutter = Models.build("Clutter", CLUTTER[rng:NextInteger(1, #CLUTTER)], rng:NextInteger(1, 99999))
					clutter:PivotTo(CF(px, 0.2, pz) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
					clutter.Parent = fillFolder
					addRect(px - 1.5, px + 1.5, pz - 1.5, pz + 1.5)
				end
			end
		end
		x += w
		sinceAlley += w
		-- eskinita (alley) every so often so you can walk between blocks
		if sinceAlley > rng:NextInteger(40, 70) then
			x += 8
			sinceAlley = 0
		else
			x += rng:NextNumber(0, 1.5)
		end
	end
	-- trash spots along this sidewalk
	for tx = x0 + 6, x1 - 6, 22 do
		local px, pz = tx + rng:NextNumber(-6, 6), frontZ - dir * rng:NextNumber(1.5, 4.5)
		if isFree(px - 0.8, px + 0.8, pz - 0.8, pz + 0.8) then
			TrashService.addSpot(trashArea, V(px, 0.4, pz))
		end
	end
end

-- A plain side street (asphalt + sidewalks) along X, with lamps, and rows of buildings on both sides.
local function sideStreet(area: string, x0: number, x1: number, z: number, rng: Random, trashArea: string)
	local len, mid = x1 - x0, (x0 + x1) / 2
	part({ Name = "Kalsada", Size = V(len, 0.2, 12), CFrame = CF(mid, 0.1, z), Color = C(64, 64, 68), Material = MAT.Asphalt, Parent = fillFolder })
	for _, side in { -1, 1 } do
		part({ Name = "Bangketa", Size = V(len, 0.35, 3), CFrame = CF(mid, 0.18, z + side * 7.5), Color = C(185, 180, 170), Material = MAT.Concrete, Parent = fillFolder })
	end
	for lx = x0 + 20, x1 - 10, 60 do
		local side = if (lx // 60) % 2 == 0 then 1 else -1
		local pos = V(lx, 0.2, z + side * 7.5)
		if isFree(lx - 1, lx + 1, pos.Z - 1, pos.Z + 1) then
			local lamp = Models.build("StreetLamp")
			lamp:PivotTo(Util.facing(pos, V(lx, 0.2, z)))
			lamp.Parent = fillFolder
			addRect(lx - 1, lx + 1, pos.Z - 1, pos.Z + 1)
		end
	end
	fillRow(area, x0, x1, z + 9, 1, rng, trashArea)
	fillRow(area, x0, x1, z - 9, -1, rng, trashArea)
end

-- Rows facing a main road (EDSA or a district's main street).
local function roadRows(area: string, x0: number, x1: number, northFront: number, southFronts: { number }, rng: Random, trashArea: string)
	fillRow(area, x0, x1, northFront, 1, rng, trashArea)
	for _, front in southFronts do
		fillRow(area, x0, x1, front, -1, rng, trashArea)
	end
end

-- Extra trash spots along the existing roads.
local function trashLine(trashArea: string, x0: number, x1: number, z: number, rng: Random)
	for tx = x0, x1, 18 do
		local px, pz = tx + rng:NextNumber(-5, 5), z + rng:NextNumber(-1.5, 1.5)
		if isFree(px - 0.8, px + 0.8, pz - 0.8, pz + 0.8) then
			TrashService.addSpot(trashArea, V(px, 0.4, pz))
		end
	end
end

local function buildDensity()
	indexWorld()
	fillFolder = Instance.new("Folder")
	fillFolder.Name = "Kabahayan"
	fillFolder.Parent = root
	local rng = Random.new(2026)

	-- Maynila (x -95..300)
	for _, z in { 175, -175, 255, -255 } do
		sideStreet("BaybayAlon", -95, 300, z, rng, "BaybayAlon")
	end
	sideStreet("BaybayAlon", 100, 300, 108, rng, "BaybayAlon")
	sideStreet("BaybayAlon", 100, 300, -112, rng, "BaybayAlon")
	roadRows("BaybayAlon", 150, 305, 24, { -48 }, rng, "BaybayAlon")
	trashLine("BaybayAlon", -70, 70, 76, rng)
	trashLine("BaybayAlon", -70, 70, -76, rng)
	trashLine("BaybayAlon", 80, 150, 12, rng)

	-- along EDSA between districts (Mandaluyong / Pasay vibe)
	roadRows("Avenue", 312, 412, 24, { -22, -48 }, rng, "Avenue1")
	roadRows("Avenue", 468, 563, 24, { -22, -48 }, rng, "Avenue1")
	roadRows("Avenue", 1037, 1363, 24, { -22, -48 }, rng, "Avenue2")
	trashLine("Avenue1", 160, 560, 16, rng)
	trashLine("Avenue1", 160, 560, -16, rng)
	trashLine("Avenue2", 1040, 1360, 16, rng)
	trashLine("Avenue2", 1040, 1360, -16, rng)

	-- Makati (CBD): mostly towers
	local mx = Config.Cities.Sentro.origin.X
	for _, z in { 150, -150, 250, -250 } do
		sideStreet("Sentro", mx - 230, mx + 230, z, rng, "Sentro")
	end
	-- between the landmarks on the main street (they keep their frontage)
	roadRows("Sentro", mx - 225, mx + 230, 36, { -36 }, rng, "Sentro")
	trashLine("Sentro", mx - 220, mx + 220, 17, rng)
	trashLine("Sentro", mx - 220, mx + 220, -17, rng)

	-- Marikina: low-rise homes and shoe shops
	local kx = Config.Cities.SanBukid.origin.X
	for _, z in { 110, -110, 190, -190 } do
		sideStreet("SanBukid", kx - 230, kx + 230, z, rng, "SanBukid")
	end
	roadRows("SanBukid", kx - 225, kx + 230, 36, { -36 }, rng, "SanBukid")
	trashLine("SanBukid", kx - 220, kx + 220, 11, rng)
	trashLine("SanBukid", kx - 220, kx + 220, -11, rng)
end

-- Phone-friendly pass over the finished world (most of our players are on phones):
--   • each building / prop streams in whole (Atomic), and far-away buildings show a cheap
--     low-detail mesh instead of vanishing (StreamingMesh), so the skyline stays full even
--     with a short streaming radius
--   • small trim pieces (window frames, signs, clutter) don't cast shadows
--   • scenery (except seats and the spawn) skips touch checks
local SMALL_PART = 3 -- studs: parts this small or smaller skip shadows
local function optimiseForMobile()
	local models, parts = 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and d.Parent and d.Parent:IsA("Folder") then
			d.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			d.LevelOfDetail = Enum.ModelLevelOfDetail.StreamingMesh
			models += 1
		elseif d:IsA("BasePart") then
			parts += 1
			-- seats need touch to sit on, spawns to spawn on
			if not (d:IsA("Seat") or d:IsA("VehicleSeat") or d:IsA("SpawnLocation")) then
				d.CanTouch = false
			end
			local size = d.Size
			if math.max(size.X, size.Y, size.Z) <= SMALL_PART then
				d.CastShadow = false
			end
		end
	end
	print(string.format("[WorldBuilder] %d models, %d parts in the city (mobile pass done)", models, parts))
end

function WorldBuilder.build()
	root = Instance.new("Folder")
	root.Name = "Kapuluan"
	root.Parent = workspace
	beginCity("BaybayAlon")

	-- remove the default baseplate from a fresh template, if any
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	setupLighting()
	buildGround()
	buildRoads()
	buildPlaza()
	buildEastSide()
	buildBeach()
	buildSpawn()
	buildBaybayExtras()

	beginCity("Avenue")
	buildAvenue()
	beginCity("Sentro")
	buildMetro()
	beginCity("SanBukid")
	buildBukid()

	buildDensity()
	optimiseForMobile()
end

return WorldBuilder

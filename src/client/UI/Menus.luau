--[[
	Menus — the station choice menu ("Ano ang gagawin mo?"), the PESO job board,
	the district picker, the Casa car dealer, jeepney destinations, and the
	Kasanayan / Relasyon / Ako / Hamon side panels.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Theme = require(script.Parent.Theme)
local Device = require(script.Parent.Device)

local create = Theme.create
local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Menus = {}

local gui: ScreenGui
local stationPanel: Frame?
local sidePanel: Frame?
local sidePanelKind: string?

local function effectSummary(def): string
	local parts = {}
	for _, id in Config.NeedOrder do
		local amount = def.effects[id]
		if amount and amount ~= 0 then
			table.insert(parts, string.format("%s%d %s", if amount > 0 then "+" else "", amount, Config.Needs[id].label))
		end
	end
	return table.concat(parts, "  ")
end

local function closeStation()
	if stationPanel then
		stationPanel:Destroy()
		stationPanel = nil
	end
end

function Menus.openStation(model: Model, stationId: string)
	closeStation()
	local cfg = Config.Stations[stationId]
	if not cfg then
		return
	end
	local rowHeight = 58
	local panel = Theme.panel({
		Name = "StationMenu",
		Size = UDim2.fromOffset(400, 64 + rowHeight * #cfg.actions + 50),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = gui,
	})
	Device.fit(panel, { minScale = 0.6 })
	stationPanel = panel
	Theme.label({
		Text = model:GetAttribute("DisplayName") or cfg.title,
		Font = Theme.fontTitle,
		TextSize = 22,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -24, 0, 28),
		Position = UDim2.fromOffset(12, 10),
		Parent = panel,
	})
	Theme.label({
		Text = "Ano ang gagawin mo?",
		TextSize = 14,
		TextColor3 = Theme.textDim,
		Size = UDim2.new(1, -24, 0, 18),
		Position = UDim2.fromOffset(12, 38),
		Parent = panel,
	})

	local pesos = player:GetAttribute("Pesos") or 0
	local cityId = model:GetAttribute("City")
	for i, actionId in cfg.actions do
		local def = Config.Actions[actionId]
		local cost = Config.scaledCost(def, cityId)
		local price = ""
		if cost > 0 then
			price = "  ·  " .. Util.formatPesos(cost)
		elseif def.pay then
			price = "  ·  Sweldo ~" .. Util.formatPesos(def.pay * Config.city(cityId).payMult)
		end
		if def.profession and player:GetAttribute("Profession") ~= def.profession then
			price ..= "  ·  🔒 " .. Config.Professions[def.profession].label
		end
		local hours = if def.hours
			then string.format("  ·  %s–%s", Util.formatHour(def.hours[1]), Util.formatHour(def.hours[2]))
			else ""
		local affordable = cost <= pesos
		local button = Theme.button({
			Text = "",
			Size = UDim2.new(1, -24, 0, rowHeight - 8),
			Position = UDim2.fromOffset(12, 64 + (i - 1) * rowHeight),
			BackgroundColor3 = if affordable then Theme.bgLight else Color3.fromRGB(70, 40, 40),
			Parent = panel,
		})
		Theme.label({
			Text = def.bubble .. "  " .. def.label .. price .. hours,
			Font = Theme.fontBold,
			TextSize = 15,
			Size = UDim2.new(1, -20, 0, 22),
			Position = UDim2.fromOffset(10, 4),
			Parent = button,
		})
		Theme.label({
			Text = effectSummary(def),
			TextSize = 12,
			TextColor3 = Theme.textDim,
			Size = UDim2.new(1, -20, 0, 18),
			Position = UDim2.fromOffset(10, 26),
			Parent = button,
		})
		button.Activated:Connect(function()
			Remotes.RequestAction:FireServer(model, actionId)
			closeStation()
		end)
	end

	local close = Theme.button({
		Text = "Isara",
		Size = UDim2.fromOffset(120, 36),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Parent = panel,
	})
	close.Activated:Connect(closeStation)

	-- close automatically if the player walks away
	task.spawn(function()
		while stationPanel == panel do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or not model.Parent or (root.Position - model:GetPivot().Position).Magnitude > 22 then
				closeStation()
				break
			end
			task.wait(0.3)
		end
	end)
end

--------------------------------------------------------------------------
-- Side panels
--------------------------------------------------------------------------
local renderChallenges: () -> Frame

local function closeSide()
	if sidePanel then
		sidePanel:Destroy()
		sidePanel = nil
		sidePanelKind = nil
	end
end

local MAX_SIDE_ROWS = 9 -- longer lists scroll
local MAX_SIDE_ROWS_PHONE = 5

local function sideFrame(title: string, rows: number): (Frame, Frame)
	local maxRows = if Device.isSmall() then MAX_SIDE_ROWS_PHONE else MAX_SIDE_ROWS
	local panel = Theme.panel({
		Name = "SidePanel",
		Size = UDim2.fromOffset(320, 60 + math.min(rows, maxRows) * 48),
		AnchorPoint = Vector2.new(1, 0.5),
		-- keep clear of the side buttons (a 3-column grid on phones)
		Position = UDim2.new(1, if Device.isSmall() then -222 else -110, 0.5, 0),
		Parent = gui,
	})
	Device.fit(panel, { minScale = 0.6 })
	Theme.label({
		Text = title,
		Font = Theme.fontTitle,
		TextSize = 20,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 10),
		Parent = panel,
	})
	local scroll = rows > maxRows
	local list = create(if scroll then "ScrollingFrame" else "Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -24, 1, -50),
		Position = UDim2.fromOffset(12, 44),
		Parent = panel,
	}, { create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	if scroll then
		local sf = list :: any
		sf.CanvasSize = UDim2.new()
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.ScrollBarThickness = 6
		sf.ScrollingDirection = Enum.ScrollingDirection.Y
	end
	return panel, list
end

local function meterRow(list: Frame, order: number, left: string, right: string, fraction: number, color: Color3)
	local row = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = order, Parent = list })
	Theme.label({ Text = left, Font = Theme.fontBold, TextSize = 15, Size = UDim2.new(0.65, 0, 0, 20), Parent = row })
	Theme.label({
		Text = right,
		TextSize = 13,
		TextColor3 = Theme.textDim,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(0.35, 0, 0, 20),
		Position = UDim2.fromScale(0.65, 0),
		Parent = row,
	})
	local bar = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(20, 16, 14),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 10),
		Position = UDim2.fromOffset(0, 26),
		Parent = row,
	}, { Theme.corner(5) })
	create("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1),
		Parent = bar,
	}, { Theme.corner(5) })
end

local function renderSkills()
	local panel, list = sideFrame("📊 Kasanayan", #Config.SkillOrder)
	for i, id in Config.SkillOrder do
		local info = Config.Skills[id]
		local xp = player:GetAttribute("Skill_" .. id) or 0
		local level = Config.skillLevel(xp)
		local progress = if level >= Config.MaxSkillLevel then 1 else (xp % Config.XpPerLevel) / Config.XpPerLevel
		meterRow(list, i, info.icon .. " " .. info.label, "Level " .. level, progress, Theme.yellow)
	end
	return panel
end

local function renderRelationships()
	local panel, list = sideFrame("❤️ Relasyon", #Config.NPCs)
	-- closest friends first
	local npcs = table.clone(Config.NPCs)
	table.sort(npcs, function(a, b)
		return (player:GetAttribute("Rel_" .. a.id) or 0) > (player:GetAttribute("Rel_" .. b.id) or 0)
	end)
	for i, npc in npcs do
		local value = player:GetAttribute("Rel_" .. npc.id) or 0
		meterRow(list, i, npc.name, Config.relationshipLabel(value), value / 100, Color3.fromRGB(240, 100, 140))
	end
	return panel
end

-- "Ako" — your own private identity. Nobody else can see this (only your age is public).
local function renderIdentity()
	local rows = {
		{ "🏠 Tirahan", if player:GetAttribute("District") then Config.city(player:GetAttribute("District")).name else "Wala pa" },
		{ "🎂 Edad", tostring(player:GetAttribute("Age") or "?") .. " taong gulang" },
	}
	for _, metric in Config.MetricOrder do
		local m = Config.Metrics[metric]
		table.insert(rows, { m.icon .. " " .. m.label, Config.tierLabel(metric, player:GetAttribute(metric)) })
	end
	local talent = Config.Skills[player:GetAttribute("Talent")]
	table.insert(rows, { "✨ Likas na galing", if talent then talent.icon .. " " .. talent.label else "?" })
	local papa = Config.Professions[player:GetAttribute("Papa")]
	local mama = Config.Professions[player:GetAttribute("Mama")]
	table.insert(rows, { "👨 Papa", if papa then papa.label else "?" })
	table.insert(rows, { "👩 Mama", if mama then mama.label else "?" })
	local edu = Config.Education[player:GetAttribute("Education") or "none"]
	table.insert(rows, { "🎓 Edukasyon", if edu then edu.label else "?" })
	local prof = Config.Professions[player:GetAttribute("Profession")]
	table.insert(rows, { "💼 Trabaho", if prof then prof.icon .. " " .. prof.label else "Wala pa" })
	table.insert(rows, { "🪪 Lisensya", if player:GetAttribute("HasLicense") then "Meron" else "Wala pa" })
	local luck = Config.dailyLuck(player:GetAttribute("LuckToday"))
	table.insert(rows, { "🎲 Swerte ngayon", luck.icon .. " " .. luck.label })
	local streak = player:GetAttribute("LoginStreak") or 0
	table.insert(rows, { "🔥 Sunod-sunod na araw", tostring(streak) })

	local panel = Theme.panel({
		Name = "SidePanel",
		Size = UDim2.fromOffset(340, 60 + #rows * 28 + 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, if Device.isSmall() then -222 else -110, 0.5, 0),
		Parent = gui,
	})
	Device.fit(panel, { minScale = 0.6 })
	Theme.label({
		Text = "🪪 Ako",
		Font = Theme.fontTitle,
		TextSize = 20,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 10),
		Parent = panel,
	})
	for i, row in rows do
		local y = 44 + (i - 1) * 28
		Theme.label({ Text = row[1], TextSize = 14, TextColor3 = Theme.textDim, Size = UDim2.new(0.5, -12, 0, 24), Position = UDim2.fromOffset(12, y), Parent = panel })
		Theme.label({ Text = row[2], Font = Theme.fontBold, TextSize = 14, Size = UDim2.new(0.5, -12, 0, 24), Position = UDim2.new(0.5, 0, 0, y), Parent = panel })
	end
	Theme.label({
		Text = "🔒 Ikaw lang ang nakakakita nito. Edad lang ang nakikita ng iba.",
		TextSize = 12,
		TextColor3 = Theme.textDim,
		TextWrapped = true,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.new(0, 12, 1, -32),
		Parent = panel,
	})
	return panel
end

-- "Hamon" — adulting challenges and the perks you've earned.
renderChallenges = function()
	local panel = Theme.panel({
		Name = "SidePanel",
		Size = UDim2.fromOffset(360, if Device.isSmall() then 330 else 470),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, if Device.isSmall() then -222 else -110, 0.5, 0),
		Parent = gui,
	})
	Device.fit(panel, { minScale = 0.6 })
	Theme.label({
		Text = "📋 Hamon ng Buhay (Adulting)",
		Font = Theme.fontTitle,
		TextSize = 20,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 10),
		Parent = panel,
	})
	local list = create("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -16, 1, -50),
		Position = UDim2.fromOffset(12, 44),
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, { create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local order = 0
	local perks = {}
	for perkId, perk in Config.Perks do
		if player:GetAttribute("Perk_" .. perkId) then
			table.insert(perks, perk.icon .. " " .. perk.label .. ": " .. perk.desc)
		end
	end
	order += 1
	Theme.label({
		Text = if #perks > 0 then "Mga perk mo:\n" .. table.concat(perks, "\n") else "Wala ka pang perk. Tapusin ang mga hamon para makakuha!",
		TextSize = 13,
		TextColor3 = Color3.fromRGB(140, 230, 140),
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, -10, 0, 20),
		LayoutOrder = order,
		Parent = list,
	})
	for _, id in Config.ChallengeOrder do
		local ch = Config.Challenges[id]
		local done = player:GetAttribute("ChDone_" .. id) == true
		local progress = math.min(player:GetAttribute("Ch_" .. ch.event) or 0, ch.goal)
		local reward = {}
		if ch.reward > 0 then
			table.insert(reward, Util.formatPesos(ch.reward))
		end
		if ch.perk then
			table.insert(reward, "perk: " .. Config.Perks[ch.perk].label)
		end
		order += 1
		local row = create("Frame", {
			BackgroundColor3 = if done then Color3.fromRGB(40, 90, 55) else Theme.bgLight,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -10, 0, 64),
			LayoutOrder = order,
			Parent = list,
		}, { Theme.corner(8) })
		Theme.label({ Text = ch.icon .. " " .. ch.title .. (if done then "  ✓" else ""), Font = Theme.fontBold, TextSize = 14, Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 4), Parent = row })
		Theme.label({ Text = ch.desc, TextSize = 12, TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 22), Parent = row })
		local goalText = if ch.event == "savings" then Util.formatPesos(progress) .. "/" .. Util.formatPesos(ch.goal) else string.format("%d/%d", progress, ch.goal)
		Theme.label({
			Text = goalText .. (if #reward > 0 then "  ·  🎁 " .. table.concat(reward, ", ") else ""),
			TextSize = 11,
			TextColor3 = Theme.yellow,
			Size = UDim2.new(1, -16, 0, 14),
			Position = UDim2.fromOffset(8, 48),
			Parent = row,
		})
	end
	return panel
end

function Menus.toggle(kind: string)
	if sidePanelKind == kind then
		closeSide()
		return
	end
	closeSide()
	sidePanelKind = kind
	sidePanel = if kind == "skills"
		then renderSkills()
		elseif kind == "identity" then renderIdentity()
		elseif kind == "challenges" then renderChallenges()
		else renderRelationships()
end

--------------------------------------------------------------------------
-- PESO job board
--------------------------------------------------------------------------
function Menus.openCareer()
	closeStation()
	local rowHeight = 50
	-- phones: show 5 jobs at a time and scroll the rest, so the text stays big enough to read
	local visibleRows = if Device.isSmall() then math.min(5, #Config.ProfessionOrder) else #Config.ProfessionOrder
	local panel = Theme.panel({
		Name = "CareerMenu",
		Size = UDim2.fromOffset(560, 70 + rowHeight * visibleRows + 54),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = gui,
	})
	Device.fit(panel, { minScale = 0.6 })
	stationPanel = panel
	local rowsHolder = create("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -24, 0, rowHeight * visibleRows),
		Position = UDim2.fromOffset(12, 70),
		CanvasSize = UDim2.fromOffset(0, rowHeight * #Config.ProfessionOrder),
		ScrollBarThickness = if visibleRows < #Config.ProfessionOrder then 6 else 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = panel,
	})

	Theme.label({
		Text = "💼 PESO — Public Employment Service Office",
		Font = Theme.fontTitle,
		TextSize = 20,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -24, 0, 28),
		Position = UDim2.fromOffset(12, 10),
		Parent = panel,
	})
	local edu = Config.Education[player:GetAttribute("Education") or "none"]
	Theme.label({
		Text = "Edukasyon mo: " .. (if edu then edu.label else "?") .. "  ·  Pumili ng trabaho. Sa mga nakalistang distrito lang ito pwedeng gawin. Night school sa Pamantasan para sa college.",
		TextSize = 13,
		TextColor3 = Theme.textDim,
		TextWrapped = true,
		Size = UDim2.new(1, -24, 0, 30),
		Position = UDim2.fromOffset(12, 38),
		Parent = panel,
	})
	local current = player:GetAttribute("Profession")
	for i, id in Config.ProfessionOrder do
		local prof = Config.Professions[id]
		local job = Config.Actions[prof.job]
		local unlocked = Config.meetsEducation(player:GetAttribute("Education"), prof.education)
		local icons = {}
		for _, cityId in prof.cities do
			table.insert(icons, Config.city(cityId).icon)
		end
		local button = Theme.button({
			Text = "",
			Size = UDim2.new(1, -10, 0, rowHeight - 6),
			Position = UDim2.fromOffset(0, (i - 1) * rowHeight),
			BackgroundColor3 = if id == current then Color3.fromRGB(40, 110, 60)
				elseif unlocked then Theme.bgLight
				else Color3.fromRGB(60, 45, 45),
			Parent = rowsHolder,
		})
		Theme.label({
			Text = prof.icon .. "  " .. prof.label .. (if id == current then "  ✓" else ""),
			Font = Theme.fontBold,
			TextSize = 15,
			Size = UDim2.new(0.55, 0, 0, 20),
			Position = UDim2.fromOffset(10, 4),
			Parent = button,
		})
		local hours = if job and job.hours
			then string.format("%s–%s", Util.formatHour(job.hours[1]), Util.formatHour(job.hours[2]))
			else "Kahit anong oras"
		Theme.label({
			Text = string.format("~%s/shift  ·  %s  ·  %s", Util.formatPesos(job and job.pay or 0), hours, table.concat(icons, " ")),
			TextSize = 12,
			TextColor3 = Theme.textDim,
			Size = UDim2.new(1, -20, 0, 18),
			Position = UDim2.fromOffset(10, 24),
			Parent = button,
		})
		local need = Config.Education[prof.education]
		Theme.label({
			Text = if unlocked then "Bukas" else "🔒 " .. (if need then need.label else prof.education),
			TextSize = 12,
			TextColor3 = if unlocked then Color3.fromRGB(140, 230, 140) else Color3.fromRGB(240, 150, 140),
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.new(0.45, -10, 0, 20),
			Position = UDim2.new(0.55, 0, 0, 4),
			Parent = button,
		})
		button.Activated:Connect(function()
			if unlocked then
				Remotes.ChooseProfession:FireServer(id)
				closeStation()
			end
		end)
	end
	local close = Theme.button({
		Text = "Isara",
		Size = UDim2.fromOffset(120, 36),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Parent = panel,
	})
	close.Activated:Connect(closeStation)
end

--------------------------------------------------------------------------
-- A centred list dialog used by the district picker, Casa and jeepney stop.
-- rows: { title, sub, right, enabled, highlight, onClick }
--------------------------------------------------------------------------
local function listDialog(name: string, title: string, subtitle: string, rows: { any }, closeText: string?, onClose: (() -> ())?)
	closeStation()
	local rowHeight = 58
	local width = 560
	local panel = Theme.panel({
		Name = name,
		Size = UDim2.fromOffset(width, 82 + rowHeight * #rows + 54),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = gui,
	})
	Device.fit(panel, { minScale = 0.6 })
	stationPanel = panel

	Theme.label({ Text = title, Font = Theme.fontTitle, TextSize = 21, TextColor3 = Theme.yellow, Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(12, 10), Parent = panel })
	Theme.label({ Text = subtitle, TextSize = 13, TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 40), Parent = panel })
	for i, row in rows do
		local button = Theme.button({
			Text = "",
			Size = UDim2.new(1, -24, 0, rowHeight - 6),
			Position = UDim2.fromOffset(12, 82 + (i - 1) * rowHeight),
			BackgroundColor3 = if row.highlight then Color3.fromRGB(40, 110, 60)
				elseif row.enabled ~= false then Theme.bgLight
				else Color3.fromRGB(60, 45, 45),
			Parent = panel,
		})
		Theme.label({ Text = row.title, Font = Theme.fontBold, TextSize = 15, Size = UDim2.new(0.62, 0, 0, 20), Position = UDim2.fromOffset(10, 5), Parent = button })
		Theme.label({ Text = row.sub or "", TextSize = 12, TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 25), Parent = button })
		Theme.label({
			Text = row.right or "",
			Font = Theme.fontBold,
			TextSize = 13,
			TextColor3 = if row.enabled ~= false then Color3.fromRGB(140, 230, 140) else Color3.fromRGB(240, 150, 140),
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.new(0.38, -10, 0, 20),
			Position = UDim2.new(0.62, 0, 0, 5),
			Parent = button,
		})
		button.Activated:Connect(function()
			if row.enabled ~= false and row.onClick then
				row.onClick()
			end
		end)
	end
	local close = Theme.button({
		Text = closeText or "Isara",
		Size = UDim2.fromOffset(140, 36),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Parent = panel,
	})
	close.Activated:Connect(function()
		closeStation()
		if onClose then
			onClose()
		end
	end)
	return panel
end

-- "Saan ka titira?" — choose (or change) the district you live in.
function Menus.openDistrict(onChosen: (() -> ())?)
	local firstTime = player:GetAttribute("District") == nil
	local rows = {}
	for _, id in Config.CityOrder do
		local city = Config.Cities[id]
		local here = player:GetAttribute("District") == id
		table.insert(rows, {
			title = city.icon .. "  " .. city.name .. " · " .. city.kind .. (if here then "  ✓" else ""),
			sub = city.desc,
			right = "Upa " .. Util.formatPesos(city.rent) .. "/araw",
			highlight = here,
			onClick = function()
				Remotes.ChooseDistrict:FireServer(id)
				closeStation()
				if onChosen then
					onChosen()
				end
			end,
		})
	end
	listDialog(
		"DistrictMenu",
		"🏠 Saan ka titira?",
		if firstTime
			then "Isang malaking lungsod ang " .. Config.CityName .. ". Pwede kang pumunta kahit saan, pero dito ang bahay mo. Libre ang unang lipat."
			else "Lipat-bahay: " .. Util.formatPesos(Config.MoveFee) .. ". Kasama mong lilipat ang mga gamit mo.",
		rows,
		if firstTime then "Mamaya na" else "Isara"
	)
end

-- Casa: buy a car (needs a license).
function Menus.openCars()
	local licensed = player:GetAttribute("HasLicense") == true
	local owned = {}
	for id in string.gmatch(player:GetAttribute("Cars") or "", "[^,]+") do
		owned[id] = true
	end
	local rows = {}
	for _, id in Config.CarOrder do
		local car = Config.Cars[id]
		local pesos = player:GetAttribute("Pesos") or 0
		table.insert(rows, {
			title = car.icon .. "  " .. car.name .. (if owned[id] then "  ✓" else ""),
			sub = car.desc .. "  ·  Bilis: " .. car.speed,
			right = if owned[id] then "Sa'yo na" else Util.formatPesos(car.price),
			enabled = licensed and not owned[id] and pesos >= car.price,
			highlight = owned[id],
			onClick = function()
				local ok, ok2, msg = pcall(function()
					return Remotes.BuyCar:InvokeServer(id)
				end)
				closeStation()
				if ok and msg then
					local HUD = require(script.Parent.HUD)
					HUD.notify(msg, if ok2 then "good" else "warn")
				end
			end,
		})
	end
	listDialog(
		"CarMenu",
		"🚗 Casa · Dakila Motors",
		if licensed
			then "Pumili ng sasakyan. May dagdag na " .. Util.formatPesos(Config.CarUpkeepPerDay) .. "/araw bawat kotse para sa gasolina at rehistro."
			else "🪪 Kailangan mo muna ng driver's license. Mag-exam sa LTO dito sa Makati (8AM–5PM).",
		rows
	)
end

-- Jeepney stop: pick where to get off.
function Menus.openJeep(stop: Model)
	local from = stop:GetAttribute("City")
	local rows = {}
	local fromIndex = table.find(Config.CityOrder, from) or 1
	for i, id in Config.CityOrder do
		if id ~= from then
			local city = Config.Cities[id]
			local fare = math.abs(i - fromIndex) * Config.JeepFarePerHop
			table.insert(rows, {
				title = city.icon .. "  " .. city.name,
				sub = city.desc,
				right = Util.formatPesos(fare),
				enabled = (player:GetAttribute("Pesos") or 0) >= fare,
				onClick = function()
					Remotes.RideJeep:FireServer(stop, id)
					closeStation()
				end,
			})
		end
	end
	listDialog("JeepMenu", "🚙 Sakayan ng Jeep", "Saan ka bababa? \"Bayad po!\" Baka may makasabay kang swerte (o malas) sa biyahe.", rows)
end

function Menus.init(screenGui: ScreenGui)
	gui = screenGui
	Remotes.OpenCareer.OnClientEvent:Connect(Menus.openCareer)
	Remotes.OpenCars.OnClientEvent:Connect(Menus.openCars)
	Remotes.OpenDistrict.OnClientEvent:Connect(function()
		Menus.openDistrict()
	end)
	Remotes.OpenJeep.OnClientEvent:Connect(function(stop)
		if typeof(stop) == "Instance" and stop:IsA("Model") then
			Menus.openJeep(stop)
		end
	end)
	Remotes.OpenMenu.OnClientEvent:Connect(function(model, stationId)
		if typeof(model) == "Instance" and model:IsA("Model") then
			Menus.openStation(model, stationId)
		end
	end)
	-- keep an open side panel live
	player.AttributeChanged:Connect(function(name)
		local identityField = name == "Profession" or name == "Age" or name == "District" or name == "Education"
			or name == "HasLicense" or name == "LuckToday" or table.find(Config.MetricOrder, name) ~= nil
		local challengeField = name:sub(1, 3) == "Ch_" or name:sub(1, 7) == "ChDone_" or name:sub(1, 5) == "Perk_"
		if sidePanelKind and (name:sub(1, 6) == "Skill_" or name:sub(1, 4) == "Rel_" or identityField or challengeField) then
			local kind = sidePanelKind
			closeSide()
			Menus.toggle(kind)
		end
	end)
end

function Menus.closeAll()
	closeStation()
	closeSide()
end

return Menus

--[[
	DiceRoll — "Dais ng Kapalaran", the dice screens.

	DiceRoll.first(gui, onDone)  — the very first login. The server has already rolled
	  2d6 for Yaman, Swerte and Galing (saved, so rejoining can't re-roll). The player
	  presses the button and watches the dice land. Odds are shown under each column.
	DiceRoll.daily(gui, onDone)  — once per new day. The player picks ONE metric to try
	  to improve; the server rolls, and the metric can only go up. The roll also sets
	  today's luck.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)

local create = Theme.create
local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local DiceRoll = {}

local W, H = 720, 440

-- chance (in %) of a 2d6 sum landing in each tier
local function tierOdds(): { number }
	local counts = { 0, 0, 0 }
	for a = 1, 6 do
		for b = 1, 6 do
			local t = Config.tierFromSum(a + b)
			counts[t] += 1
		end
	end
	return { math.floor(counts[1] / 36 * 100 + 0.5), math.floor(counts[2] / 36 * 100 + 0.5), math.floor(counts[3] / 36 * 100 + 0.5) }
end

-- Smallest 2d6 sum that lands in `tier`.
local function minSumFor(tier: number): number
	for s = 2, 12 do
		if Config.tierFromSum(s) >= tier then
			return s
		end
	end
	return 13
end

-- Cosmetic dice that match a tier (for saves made before dice faces were stored).
local function fakeDice(tier: number): { number }
	for _ = 1, 200 do
		local a, b = math.random(1, 6), math.random(1, 6)
		if Config.tierFromSum(a + b) == tier then
			return { a, b }
		end
	end
	return { 3, 4 }
end

local function overlayAndPanel(gui: ScreenGui, name: string)
	local overlay = create("Frame", {
		Name = name,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.25,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 50,
		Parent = gui,
	})
	local panel = Theme.panel({
		Size = UDim2.fromOffset(W, H),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 51,
		Parent = overlay,
	})
	local uiScale = create("UIScale", {})
	uiScale.Parent = panel
	local function rescale()
		local view = workspace.CurrentCamera.ViewportSize
		uiScale.Scale = math.max(math.min(1, (view.X - 24) / W, (view.Y - 24) / H), 0.45)
	end
	rescale()
	local conn = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	local function close()
		conn:Disconnect()
		overlay:Destroy()
	end
	return panel, close
end

local function text(panel: Instance, props)
	props.ZIndex = 52
	props.Parent = props.Parent or panel
	return Theme.label(props)
end

-- A die: a rounded square with a big number. Returns the label to change.
local function die(parent: Instance, x: number, y: number): TextLabel
	local box = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(250, 245, 235),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(52, 52),
		Position = UDim2.fromOffset(x, y),
		ZIndex = 52,
		Parent = parent,
	}, { Theme.corner(10), Theme.stroke(Theme.red, 2) })
	return text(box, {
		Text = "?",
		Font = Theme.fontTitle,
		TextSize = 30,
		TextColor3 = Theme.red,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromScale(1, 1),
		Parent = box,
	})
end

local function tumble(labels: { TextLabel }, final: { number }, spins: number)
	for n = 1, spins do
		for _, label in labels do
			label.Text = tostring(math.random(1, 6))
		end
		task.wait(0.04 + n / spins * 0.09)
	end
	for i, label in labels do
		label.Text = tostring(final[i])
		TweenService:Create(label, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 36 }):Play()
	end
end

local function bigButton(panel: Instance, label: string, color: Color3)
	return Theme.button({
		Text = label,
		TextSize = 22,
		Font = Theme.fontTitle,
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(260, 52),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		ZIndex = 52,
		Parent = panel,
	})
end

--------------------------------------------------------------------------
-- First login
--------------------------------------------------------------------------
function DiceRoll.first(gui: ScreenGui, onDone: () -> ())
	local panel, close = overlayAndPanel(gui, "DiceFirst")
	text(panel, {
		Text = "🎲 Dais ng Kapalaran",
		Font = Theme.fontTitle,
		TextSize = 30,
		TextColor3 = Theme.yellow,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.fromOffset(0, 14),
	})
	text(panel, {
		Text = "Bagong salta ka sa " .. Config.CityName .. ". Hindi mo pinipili ang simula mo, pero araw-araw may pagkakataon kang sumwerte.",
		TextSize = 15,
		TextColor3 = Theme.textDim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, -40, 0, 40),
		Position = UDim2.fromOffset(20, 52),
	})

	local odds = tierOdds()
	local saved = string.split(player:GetAttribute("FirstDice") or "", "|")
	local columns = {}
	local colW, gap = 210, 14
	local startX = (W - (3 * colW + 2 * gap)) / 2
	for i, metric in Config.MetricOrder do
		local m = Config.Metrics[metric]
		local frame = create("Frame", {
			BackgroundColor3 = Theme.bgLight,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(colW, 200),
			Position = UDim2.fromOffset(startX + (i - 1) * (colW + gap), 100),
			ZIndex = 52,
			Parent = panel,
		}, { Theme.corner(12) })
		text(frame, {
			Text = m.icon .. " " .. m.label .. " (" .. m.english .. ")",
			Font = Theme.fontBold,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.fromOffset(0, 8),
			Parent = frame,
		})
		local dice = { die(frame, colW / 2 - 58, 38), die(frame, colW / 2 + 6, 38) }
		local result = text(frame, {
			Text = "",
			Font = Theme.fontTitle,
			TextSize = 20,
			TextColor3 = Theme.yellow,
			TextXAlignment = Enum.TextXAlignment.Center,
			Size = UDim2.new(1, 0, 0, 26),
			Position = UDim2.fromOffset(0, 98),
			Parent = frame,
		})
		local oddsLines = {}
		for t = 1, 3 do
			local lo, hi = minSumFor(t), (if t < 3 then minSumFor(t + 1) - 1 else 12)
			table.insert(oddsLines, string.format("%d–%d  %s  %d%%", lo, hi, m.tiers[t].label, odds[t]))
		end
		text(frame, {
			Text = table.concat(oddsLines, "\n"),
			TextSize = 13,
			TextColor3 = Theme.textDim,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			Size = UDim2.new(1, -8, 0, 60),
			Position = UDim2.fromOffset(4, 130),
			Parent = frame,
		})
		local tier = player:GetAttribute(metric) or 2
		local faces = {}
		for face in string.gmatch(saved[i] or "", "%d+") do
			table.insert(faces, tonumber(face))
		end
		if #faces ~= 2 or Config.tierFromSum(faces[1] + faces[2]) ~= tier then
			faces = fakeDice(tier)
		end
		columns[i] = { dice = dice, faces = faces, result = result, label = m.tiers[tier].label }
	end

	local summary = text(panel, {
		Text = "",
		Font = Theme.fontBold,
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, -40, 0, 44),
		Position = UDim2.fromOffset(20, 310),
	})
	local button = bigButton(panel, "Ihagis ang Dais!", Theme.red)

	local state = "ready"
	button.Activated:Connect(function()
		if state == "ready" then
			state = "rolling"
			button.Text = "..."
			for i, col in columns do
				task.spawn(function()
					tumble(col.dice, col.faces, 12 + i * 6)
					col.result.Text = string.format("%d → %s", col.faces[1] + col.faces[2], col.label)
				end)
			end
			task.wait(3.6)
			local province = Config.Provinces[player:GetAttribute("Province")]
			local papa = Config.Professions[player:GetAttribute("Papa")]
			local mama = Config.Professions[player:GetAttribute("Mama")]
			local talent = Config.Skills[player:GetAttribute("Talent")]
			summary.Text = string.format(
				"Lumuwas ka galing %s. Si Papa ay %s at si Mama ay %s. Likas kang magaling sa %s.",
				province and province.name or "probinsya",
				papa and papa.label:lower() or "?",
				mama and mama.label:lower() or "?",
				talent and talent.label:lower() or "?"
			)
			button.Text = "Simulan ang Adulting!"
			button.BackgroundColor3 = Theme.green
			state = "done"
		elseif state == "done" then
			state = "closed"
			close()
			onDone()
		end
	end)
end

--------------------------------------------------------------------------
-- Daily roll
--------------------------------------------------------------------------
function DiceRoll.daily(gui: ScreenGui, onDone: () -> ())
	local panel, close = overlayAndPanel(gui, "DiceDaily")
	text(panel, {
		Text = "🎲 Dais ng Araw",
		Font = Theme.fontTitle,
		TextSize = 30,
		TextColor3 = Theme.yellow,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.fromOffset(0, 14),
	})
	local streak = player:GetAttribute("LoginStreak") or 0
	text(panel, {
		Text = "Bagong araw, bagong swerte! Pumili ng ISA na susubukan mong pagandahin. Hindi ito bababa, kahit malas ang tira mo."
			.. (if streak >= 2 then string.format("  🔥 %d araw na sunod-sunod!", streak) else ""),
		TextSize = 15,
		TextColor3 = Theme.textDim,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, -40, 0, 40),
		Position = UDim2.fromOffset(20, 52),
	})

	local buttons = {}
	local colW, gap = 210, 14
	local startX = (W - (3 * colW + 2 * gap)) / 2
	for i, metric in Config.MetricOrder do
		local m = Config.Metrics[metric]
		local tier = player:GetAttribute(metric) or 2
		local need = if tier < 3 then string.format("Kailangan: %d pataas para umangat", minSumFor(tier + 1)) else "Pinakamataas na! (para sa swerte lang)"
		local b = Theme.button({
			Text = "",
			Size = UDim2.fromOffset(colW, 96),
			Position = UDim2.fromOffset(startX + (i - 1) * (colW + gap), 100),
			BackgroundColor3 = Theme.bgLight,
			ZIndex = 52,
			Parent = panel,
		})
		text(b, { Text = m.icon .. " " .. m.label, Font = Theme.fontBold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 8), Parent = b })
		text(b, { Text = m.tiers[tier].label, Font = Theme.fontTitle, TextSize = 20, TextColor3 = Theme.yellow, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 34), Parent = b })
		text(b, { Text = need, TextSize = 12, TextColor3 = Theme.textDim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, -8, 0, 30), Position = UDim2.fromOffset(4, 62), Parent = b })
		buttons[i] = { button = b, metric = metric }
	end

	local diceLabels = { die(panel, W / 2 - 58, 214), die(panel, W / 2 + 6, 214) }
	local result = text(panel, {
		Text = "",
		Font = Theme.fontBold,
		TextSize = 16,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, -40, 0, 70),
		Position = UDim2.fromOffset(20, 278),
	})
	local done = bigButton(panel, "Mamaya na lang", Theme.bgLight)

	local state = "choosing"
	for _, entry in buttons do
		entry.button.Activated:Connect(function()
			if state ~= "choosing" then
				return
			end
			state = "rolling"
			done.Visible = false
			for _, other in buttons do
				other.button.BackgroundColor3 = if other == entry then Theme.blue else Color3.fromRGB(45, 38, 34)
			end
			local ok, res = pcall(function()
				return Remotes.RollDaily:InvokeServer(entry.metric)
			end)
			if not ok or type(res) ~= "table" then
				result.Text = "Hindi natuloy ang tira. Subukan ulit mamaya."
				state = "finished"
				done.Visible = true
				done.Text = "Sige"
				return
			end
			tumble(diceLabels, res.dice, 18)
			local m = Config.Metrics[res.metric]
			local lines = {}
			table.insert(lines, string.format("Tira: %d%s = %d", res.dice[1] + res.dice[2], if res.bonus > 0 then " + " .. res.bonus .. " bonus" else "", res.total))
			if res.newTier > res.oldTier then
				table.insert(lines, string.format("🎉 Umangat ang %s mo: %s → %s!", m.label, m.tiers[res.oldTier].label, m.tiers[res.newTier].label))
			else
				table.insert(lines, string.format("Hindi umangat ang %s ngayon. Bukas ulit!", m.label))
			end
			table.insert(lines, string.format("%s Ngayong araw: %s", res.luckIcon, res.luck))
			result.Text = table.concat(lines, "\n")
			state = "finished"
			done.Text = "Tara na!"
			done.BackgroundColor3 = Theme.green
			done.Visible = true
		end)
	end
	done.Activated:Connect(function()
		if state == "rolling" then
			return
		end
		close()
		onDone()
	end)
end

return DiceRoll

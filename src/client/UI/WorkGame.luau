--[[
	WorkGame — the playable job shift (about 3 minutes).

	When a job starts, the server fires ShiftStart. This screen then asks the server for
	one task at a time (Remotes.WorkTask) and plays it:
	  choice   — read the customer / student / patient and pick the right answer
	  timing   — press when the needle is in the green zone (a few rounds)
	  tap      — tap the targets as they pop up, avoid the decoys
	  sequence — memorise a short sequence of icons, then repeat it
	Every task pays right away. When time runs out the server fires ShiftEnd with a summary
	(and a "Bonus ni Boss" if you did well).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Util = require(ReplicatedStorage.Shared.Util)
local Theme = require(script.Parent.Theme)
local Device = require(script.Parent.Device)

local create = Theme.create
local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local WorkGame = {}

local PANEL_W, PANEL_H = 600, 440
local AREA_H = 270

local gui: ScreenGui
local onStop: () -> ()
local root: Frame? = nil
local area: Frame
local titleLabel: TextLabel
local statusLabel: TextLabel
local feedback: TextLabel
local clock: RBXScriptConnection? = nil

local session = {
	token = 0, -- bumps whenever a task ends or the screen closes, so old callbacks stop
	endsAt = 0,
	earned = 0,
	done = 0,
	label = "",
	current = nil :: any,
}

local function clearArea()
	for _, child in area:GetChildren() do
		child:Destroy()
	end
end

local function label(props)
	props.ZIndex = props.ZIndex or 62
	return Theme.label(props)
end

local function button(props)
	props.ZIndex = props.ZIndex or 62
	return Theme.button(props)
end

local function promptText(text: string)
	return label({
		Text = text,
		TextSize = 17,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 62),
		Parent = area,
	})
end

local function refreshStatus()
	if not root then
		return
	end
	local left = math.floor(math.max(0, session.endsAt - os.clock()))
	statusLabel.Text = string.format("⏱ %d:%02d   ·   💵 +%s   ·   ✔ %d", left // 60, left % 60, Util.formatPesos(session.earned), session.done)
end

local runTask: (task: any) -> ()

local function submit(answer: any)
	local token = session.token + 1
	session.token = token
	for _, d in area:GetDescendants() do
		if d:IsA("GuiButton") then
			d.Active = false
			d.AutoButtonColor = false
		end
	end
	task.spawn(function()
		local ok, result = pcall(function()
			return Remotes.WorkTask:InvokeServer(answer)
		end)
		if session.token ~= token or not root then
			return
		end
		if not ok or not result then
			return -- the shift ended; ShiftEnd shows the summary
		end
		if result.retry then
			feedback.Text = result.text
			feedback.TextColor3 = Theme.toast.warn
			task.wait(1)
			if session.token == token and root then
				runTask(session.current)
			end
			return
		end
		session.done += 1
		session.earned += result.pay or 0
		refreshStatus()
		local score = result.score or 0
		feedback.Text = (result.text or "") .. (if (result.pay or 0) > 0 then "   +" .. Util.formatPesos(result.pay) else "")
		feedback.TextColor3 = if score >= 0.7 then Theme.green elseif score >= 0.4 then Theme.yellow else Color3.fromRGB(240, 110, 110)
		task.wait(1.1)
		if session.token == token and root and result.task then
			runTask(result.task)
		end
	end)
end

--------------------------------------------------------------------------
-- Task screens
--------------------------------------------------------------------------
local function playChoice(t)
	promptText(t.prompt)
	local grid = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 190),
		Position = UDim2.fromOffset(0, 70),
		Parent = area,
	}, {
		create("UIGridLayout", {
			CellSize = UDim2.new(0.5, -6, 0, 86),
			CellPadding = UDim2.fromOffset(10, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for i, option in t.options do
		local b = button({
			Text = option,
			TextSize = 16,
			TextWrapped = true,
			LayoutOrder = i,
			Parent = grid,
		})
		Theme.padding(8).Parent = b
		b.Activated:Connect(function()
			if b.Active then
				submit(i)
			end
		end)
	end
end

local function playTiming(t)
	local token = session.token
	promptText(t.prompt)
	local roundLabel = label({
		Text = "",
		Font = Theme.fontBold,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, 0, 0, 22),
		Position = UDim2.fromOffset(0, 66),
		Parent = area,
	})
	local bar = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(20, 16, 14),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, 96),
		ZIndex = 62,
		Parent = area,
	}, { Theme.corner(10) })
	local zone = create("Frame", {
		BackgroundColor3 = Theme.green,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(t.zone, 0, 1, 0),
		ZIndex = 63,
		Parent = bar,
	}, { Theme.corner(8) })
	local needle = create("TextLabel", {
		Text = t.icon,
		TextSize = 26,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(34, 44),
		Position = UDim2.fromScale(0, 0.5),
		ZIndex = 65,
		Parent = bar,
	})
	create("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(0, 3, 1, 0),
		Position = UDim2.fromScale(0.5, 0),
		ZIndex = 64,
		Parent = needle,
	})
	local press = button({
		Text = "PINDUTIN! " .. t.icon,
		TextSize = 22,
		BackgroundColor3 = Theme.blue,
		Size = UDim2.new(1, 0, 0, 64),
		Position = UDim2.fromOffset(0, 160),
		Parent = area,
	})

	local round, total = 1, 0
	local center = 0.5
	local speed = t.speed
	local x = 0
	local start = os.clock()
	local waiting = false

	local function newRound()
		roundLabel.Text = string.format("Round %d / %d", round, t.rounds)
		center = math.random() * (1 - t.zone - 0.1) + t.zone / 2 + 0.05
		zone.Position = UDim2.fromScale(center, 0)
		start = os.clock()
		waiting = false
	end
	newRound()

	local conn
	conn = RunService.RenderStepped:Connect(function()
		if session.token ~= token or not needle.Parent then
			conn:Disconnect()
			return
		end
		if waiting then
			return
		end
		-- ping-pong 0 → 1 → 0
		local phase = ((os.clock() - start) * speed) % 2
		x = if phase < 1 then phase else 2 - phase
		needle.Position = UDim2.fromScale(x, 0.5)
	end)

	press.Activated:Connect(function()
		if waiting or session.token ~= token then
			return
		end
		waiting = true
		local off = math.abs(x - center)
		local points = if off <= t.zone / 2 then 1 elseif off <= t.zone then 0.5 else 0
		total += points
		roundLabel.Text = if points == 1 then "✅ Sakto!" elseif points > 0 then "🟡 Malapit!" else "❌ Sablay!"
		task.delay(0.7, function()
			if session.token ~= token then
				return
			end
			if round >= t.rounds then
				conn:Disconnect()
				submit(total / t.rounds)
			else
				round += 1
				speed *= 1.15
				newRound()
			end
		end)
	end)
end

local function playTap(t)
	local token = session.token
	promptText(t.prompt)
	local COLS, ROWS = 6, 3
	local field = create("Frame", {
		BackgroundColor3 = Color3.fromRGB(20, 16, 14),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 190),
		Position = UDim2.fromOffset(0, 70),
		ZIndex = 62,
		Parent = area,
	}, { Theme.corner(10) })
	local hitsLabel = label({
		Text = "",
		Font = Theme.fontBold,
		TextColor3 = Theme.yellow,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(0, 44),
		Parent = area,
	})

	local hits = 0
	local busy = {}
	local function showHits()
		hitsLabel.Text = string.format("%s %d / %d", t.icon, hits, t.count)
	end
	showHits()

	-- the list of things that pop up: every target, plus some decoys mixed in
	local spawns = {}
	for _ = 1, t.count do
		table.insert(spawns, true)
	end
	if t.decoy then
		for _ = 1, math.floor(t.count / 3) do
			table.insert(spawns, math.random(2, #spawns), false)
		end
	end

	task.spawn(function()
		task.wait(0.6)
		for _, isTarget in spawns do
			if session.token ~= token then
				return
			end
			local cell
			for _ = 1, 20 do
				local c = math.random(1, COLS * ROWS)
				if not busy[c] then
					cell = c
					break
				end
			end
			if cell then
				busy[cell] = true
				local col, row = (cell - 1) % COLS, (cell - 1) // COLS
				local b = create("TextButton", {
					Text = if isTarget then t.icon else t.decoy,
					TextSize = 34,
					BackgroundColor3 = Theme.bgLight,
					BackgroundTransparency = 0.2,
					AutoButtonColor = true,
					BorderSizePixel = 0,
					Size = UDim2.new(1 / COLS, -10, 1 / ROWS, -10),
					Position = UDim2.new(col / COLS, 5, row / ROWS, 5),
					ZIndex = 64,
					Parent = field,
				}, { Theme.corner(10) })
				local gone = false
				b.Activated:Connect(function()
					if gone or session.token ~= token then
						return
					end
					gone = true
					busy[cell] = nil
					if isTarget then
						hits += 1
					else
						hits = math.max(0, hits - 1)
						feedback.Text = "Ay! Hindi 'yan!"
						feedback.TextColor3 = Color3.fromRGB(240, 110, 110)
					end
					showHits()
					b:Destroy()
				end)
				task.delay(t.life, function()
					if not gone then
						gone = true
						busy[cell] = nil
						b:Destroy()
					end
				end)
			end
			task.wait(t.life * 0.55)
		end
		task.wait(t.life)
		if session.token == token then
			submit(hits)
		end
	end)
end

local function playSequence(t)
	local token = session.token
	promptText(t.prompt)
	local big = label({
		Text = "",
		TextSize = 64,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 90),
		Position = UDim2.fromOffset(0, 66),
		Parent = area,
	})
	local entered = label({
		Text = "",
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 40),
		Position = UDim2.fromOffset(0, 150),
		Parent = area,
	})
	task.spawn(function()
		task.wait(0.5)
		for i, index in t.sequence do
			if session.token ~= token then
				return
			end
			big.Text = t.symbols[index]
			entered.Text = string.format("Tandaan! (%d/%d)", i, #t.sequence)
			entered.TextSize = 18
			task.wait(0.8)
			big.Text = ""
			task.wait(0.2)
		end
		if session.token ~= token then
			return
		end
		big.Text = "❓"
		entered.Text = ""
		entered.TextSize = 30
		local answer, shown = {}, {}
		local row = create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 64),
			Position = UDim2.fromOffset(0, 200),
			Parent = area,
		}, {
			create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 8),
			}),
		})
		for index, symbol in t.symbols do
			local b = button({ Text = symbol, TextSize = 30, Size = UDim2.fromOffset(64, 60), Parent = row })
			b.Activated:Connect(function()
				if session.token ~= token or #answer >= #t.sequence then
					return
				end
				table.insert(answer, index)
				table.insert(shown, symbol)
				entered.Text = table.concat(shown, " ")
				if #answer >= #t.sequence then
					submit(answer)
				end
			end)
		end
	end)
end

function runTask(t)
	if not root or not t then
		return
	end
	session.token += 1
	session.current = t
	clearArea()
	titleLabel.Text = string.format("%s  (#%d)", t.title, t.number or session.done + 1)
	feedback.Text = ""
	if t.kind == "choice" then
		playChoice(t)
	elseif t.kind == "timing" then
		playTiming(t)
	elseif t.kind == "tap" then
		playTap(t)
	elseif t.kind == "sequence" then
		playSequence(t)
	end
end

--------------------------------------------------------------------------
-- Open / close
--------------------------------------------------------------------------
function WorkGame.close()
	session.token += 1
	if clock then
		clock:Disconnect()
		clock = nil
	end
	if root then
		root:Destroy()
		root = nil
	end
end

function WorkGame.isOpen(): boolean
	return root ~= nil
end

local function build(info)
	WorkGame.close()
	local panel = Theme.panel({
		Name = "WorkGame",
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, if Device.isSmall() then 0.5 else 0.45, 0),
		ZIndex = 60,
		Parent = gui,
	})
	root = panel
	-- On phones the shift screen takes the whole height (the HUD sits behind it), so it
	-- stays big enough to tap. On bigger screens leave room for the HUD below.
	if Device.isSmall() then
		Device.fit(panel, { marginX = 12, marginY = 8, minScale = 0.55 })
	else
		Device.fit(panel, { marginX = 16, reserveY = 120, minScale = 0.4 })
	end

	label({
		Text = "💼 " .. info.label,
		Font = Theme.fontTitle,
		TextSize = 20,
		TextColor3 = Theme.yellow,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 8),
		Parent = panel,
	})
	statusLabel = label({
		Text = "",
		Font = Theme.fontBold,
		TextSize = 14,
		TextColor3 = Theme.textDim,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.fromOffset(12, 8),
		Parent = panel,
	})
	titleLabel = label({
		Text = "",
		Font = Theme.fontBold,
		TextSize = 18,
		Size = UDim2.new(1, -24, 0, 24),
		Position = UDim2.fromOffset(12, 40),
		Parent = panel,
	})
	area = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, AREA_H),
		Position = UDim2.fromOffset(12, 70),
		ZIndex = 61,
		Parent = panel,
	})
	feedback = label({
		Text = "",
		Font = Theme.fontBold,
		TextSize = 15,
		TextWrapped = true,
		Size = UDim2.new(1, -190, 0, 44),
		Position = UDim2.fromOffset(12, PANEL_H - 56),
		Parent = panel,
	})
	return panel
end

function WorkGame.open(info)
	local panel = build(info)
	session.endsAt = os.clock() + (info.seconds or 180)
	session.earned = 0
	session.done = 0
	session.label = info.label
	local stop = button({
		Text = "Itigil ang shift",
		BackgroundColor3 = Theme.red,
		Size = UDim2.fromOffset(160, 40),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Parent = panel,
	})
	stop.Activated:Connect(onStop)
	clock = RunService.Heartbeat:Connect(refreshStatus)
	refreshStatus()

	titleLabel.Text = string.format("Sweldo hanggang %s ngayong shift. Galingan mo!", Util.formatPesos(info.pay or 0))
	local token = session.token
	task.spawn(function()
		task.wait(1.2)
		if session.token ~= token or not root then
			return
		end
		local ok, result = pcall(function()
			return Remotes.WorkTask:InvokeServer(nil)
		end)
		if ok and result and result.task and session.token == token then
			runTask(result.task)
		end
	end)
end

function WorkGame.finish(summary)
	if not root then
		return
	end
	session.token += 1
	if clock then
		clock:Disconnect()
		clock = nil
	end
	local panel = root :: Frame
	clearArea()
	for _, child in panel:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	feedback.Text = ""
	titleLabel.Text = if summary.finished then "✅ Tapos na ang shift mo!" else "⏹️ Itinigil mo ang shift."
	statusLabel.Text = ""
	local lines = {
		string.format("💵 Kinita: %s", Util.formatPesos(summary.earned or 0)),
		string.format("✔ Maayos na nagawa: %d sa %d", summary.good or 0, summary.answered or 0),
	}
	if (summary.bonus or 0) > 0 then
		table.insert(lines, string.format("🎉 Bonus ni Boss: +%s (ang galing mo ngayon!)", Util.formatPesos(summary.bonus)))
	elseif summary.finished then
		table.insert(lines, "Tip: Kapag 80% ng gawain ay maayos, may Bonus ni Boss!")
	end
	label({
		Text = table.concat(lines, "\n"),
		TextSize = 18,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Size = UDim2.new(1, 0, 0, 120),
		Position = UDim2.fromOffset(0, 20),
		Parent = area,
	})
	local ok = button({
		Text = "Sige!",
		BackgroundColor3 = Theme.blue,
		Size = UDim2.fromOffset(160, 44),
		Position = UDim2.fromOffset(0, 160),
		Parent = area,
	})
	ok.Activated:Connect(WorkGame.close)
	task.delay(12, function()
		if root == panel then
			WorkGame.close()
		end
	end)
end

function WorkGame.init(screenGui: ScreenGui, stopShift: () -> ())
	gui = screenGui
	onStop = stopShift
	Remotes.ShiftStart.OnClientEvent:Connect(WorkGame.open)
	Remotes.ShiftEnd.OnClientEvent:Connect(WorkGame.finish)
end

return WorkGame

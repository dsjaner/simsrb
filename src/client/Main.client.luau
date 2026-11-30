--[[
	Bahay Buhay — client entry point.
	Builds the HUD, menus, build mode and car controls, runs the first-login and
	daily dice, and cancels actions when the player moves.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local Device = require(script.Parent.UI:WaitForChild("Device"))
local HUD = require(script.Parent.UI.HUD)
local Menus = require(script.Parent.UI.Menus)
local BuildMode = require(script.Parent:WaitForChild("BuildMode"))
local DiceRoll = require(script.Parent.UI:WaitForChild("DiceRoll"))
local CarDrive = require(script.Parent:WaitForChild("CarDrive"))
local MapView = require(script.Parent.UI:WaitForChild("MapView"))
local WorkGame = require(script.Parent.UI:WaitForChild("WorkGame"))

-- wait for the server to finish loading our save
if not player:GetAttribute("Loaded") then
	player:GetAttributeChangedSignal("Loaded"):Wait()
end

local gui = Instance.new("ScreenGui")
gui.Name = "BahayBuhayHUD"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function cancelAction()
	if player:GetAttribute("CurrentAction") then
		Remotes.CancelAction:FireServer()
	end
end

--------------------------------------------------------------------------
-- Lighter graphics on phones: bloom and sun rays are full-screen effects that cost a lot
-- on mobile GPUs and are barely visible on a small screen. (Only changes this player's view.)
--------------------------------------------------------------------------
if Device.isTouch() then
	local Lighting = game:GetService("Lighting")
	local function lighten(effect: Instance)
		if effect:IsA("BloomEffect") or effect:IsA("SunRaysEffect") or effect:IsA("DepthOfFieldEffect") or effect:IsA("BlurEffect") then
			(effect :: PostEffect).Enabled = false
		end
	end
	for _, effect in Lighting:GetChildren() do
		lighten(effect)
	end
	Lighting.ChildAdded:Connect(lighten)
end

HUD.init(gui, cancelAction)
Menus.init(gui)
BuildMode.init(gui, HUD.notify)
CarDrive.init(gui)
MapView.init(gui)
WorkGame.init(gui, cancelAction)

Remotes.Notify.OnClientEvent:Connect(function(text, kind)
	HUD.notify(text, kind)
end)

--------------------------------------------------------------------------
-- Side buttons
--------------------------------------------------------------------------
-- Desktop: one column on the right edge. Phones: a 3x3 grid in the top-right corner, so the
-- buttons stay above the jump button and the middle of the screen stays free.
local small = Device.isSmall()
local touch = Device.isTouch()
local CELL_W = if small then 66 else 90
local CELL_H = 52
local GAP = if small then 5 else 6
local layout: Instance
if small then
	layout = Theme.create("UIGridLayout", {
		CellSize = UDim2.fromOffset(CELL_W, CELL_H),
		CellPadding = UDim2.fromOffset(GAP, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
else
	layout = Theme.create("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder })
end
local buttons = Theme.create("Frame", {
	Name = "Buttons",
	BackgroundTransparency = 1,
	Size = if small then UDim2.fromOffset(3 * CELL_W + 2 * GAP, 3 * CELL_H + 2 * GAP) else UDim2.fromOffset(CELL_W, 8 * (CELL_H + GAP)),
	AnchorPoint = if small then Vector2.new(1, 0) else Vector2.new(1, 0.5),
	Position = if small then UDim2.new(1, -8, 0, 6) else UDim2.new(1, -12, 0.5, 0),
	Parent = gui,
}, { layout })

local function sideButton(order: number, icon: string, text: string, onClick: () -> ())
	local button = Theme.button({
		Text = "",
		LayoutOrder = order,
		Size = UDim2.fromOffset(CELL_W, CELL_H),
		BackgroundColor3 = Theme.bg,
		BackgroundTransparency = Theme.panelTransparency,
		Parent = buttons,
	})
	Theme.stroke().Parent = button
	Theme.label({ Text = icon, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 30), Parent = button })
	local caption = Theme.label({
		Text = text,
		Font = Theme.fontBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, -4, 0, 20),
		Position = UDim2.fromOffset(2, 30),
		Parent = button,
	})
	if small then
		-- shrink long words like "Kasanayan" to fit the narrow phone buttons
		caption.TextScaled = true
		Theme.create("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 10, Parent = caption })
	end
	button.Activated:Connect(onClick)
end

sideButton(1, "🏠", "Bahay", function()
	Remotes.GoHome:FireServer()
end)
sideButton(2, "🔨", if touch then "Gawa" else "Gawa (B)", BuildMode.toggle)
sideButton(3, "📊", "Kasanayan", function()
	Menus.toggle("skills")
end)
sideButton(4, "❤️", "Relasyon", function()
	Menus.toggle("relationships")
end)
sideButton(5, "🪪", "Ako", function()
	Menus.toggle("identity")
end)
sideButton(6, "📋", "Hamon", function()
	Menus.toggle("challenges")
end)
sideButton(7, "🚗", "Kotse", function()
	Remotes.SpawnCar:FireServer()
end)
sideButton(8, "🗺️", if touch then "Mapa" else "Mapa (M)", MapView.toggle)

-- First time here? Roll the Dais ng Kapalaran, then choose where to live.
-- Coming back on a new day? Roll the daily dice.
local function pickDistrictIfNeeded()
	if not player:GetAttribute("District") then
		Menus.openDistrict()
	end
end

if not player:GetAttribute("IdentitySeen") then
	DiceRoll.first(gui, function()
		Remotes.IdentitySeen:FireServer()
		pickDistrictIfNeeded()
	end)
elseif player:GetAttribute("DailyRollReady") then
	DiceRoll.daily(gui, pickDistrictIfNeeded)
else
	pickDistrictIfNeeded()
end

--------------------------------------------------------------------------
-- Moving or jumping cancels the current action (works on keyboard, gamepad and touch)
--------------------------------------------------------------------------
local lastCancel = 0
local function requestCancel()
	-- during a job shift you play the WorkGame with the mouse/touch; only "Itigil" stops it
	if WorkGame.isOpen() then
		return
	end
	if os.clock() - lastCancel > 0.5 then
		lastCancel = os.clock()
		cancelAction()
	end
end

UserInputService.JumpRequest:Connect(function()
	-- ignore the first moments of an action so a held key doesn't instantly cancel it
	if (player:GetAttribute("ActionProgress") or 0) > 0.02 then
		requestCancel()
	end
end)

RunService.RenderStepped:Connect(function()
	if not player:GetAttribute("CurrentAction") then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.MoveDirection.Magnitude > 0.1 and (player:GetAttribute("ActionProgress") or 0) > 0.02 then
		requestCancel()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.M then
		MapView.toggle()
	elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
		Menus.closeAll()
		MapView.close()
	end
end)

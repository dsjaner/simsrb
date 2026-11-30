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

HUD.init(gui, cancelAction)
Menus.init(gui)
BuildMode.init(gui, HUD.notify)
CarDrive.init()
MapView.init(gui)
WorkGame.init(gui, cancelAction)

Remotes.Notify.OnClientEvent:Connect(function(text, kind)
	HUD.notify(text, kind)
end)

--------------------------------------------------------------------------
-- Side buttons
--------------------------------------------------------------------------
local buttons = Theme.create("Frame", {
	Name = "Buttons",
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(90, 8 * 58),
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.5, 0),
	Parent = gui,
}, {
	Theme.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local function sideButton(order: number, icon: string, text: string, onClick: () -> ())
	local button = Theme.button({
		Text = "",
		LayoutOrder = order,
		Size = UDim2.fromOffset(90, 52),
		BackgroundColor3 = Theme.bg,
		BackgroundTransparency = Theme.panelTransparency,
		Parent = buttons,
	})
	Theme.stroke().Parent = button
	Theme.label({ Text = icon, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 30), Parent = button })
	Theme.label({
		Text = text,
		Font = Theme.fontBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(0, 30),
		Parent = button,
	})
	button.Activated:Connect(onClick)
end

sideButton(1, "🏠", "Bahay", function()
	Remotes.GoHome:FireServer()
end)
sideButton(2, "🔨", "Gawa (B)", BuildMode.toggle)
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
sideButton(8, "🗺️", "Mapa (M)", MapView.toggle)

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

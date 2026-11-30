--[[
	CarDrive — drives your car while you sit in its DriveSeat.

	The server gives the driver network ownership of the car, so this client
	simulates it. Each frame we read the VehicleSeat's throttle/steer (keyboard
	W/S/A/D, gamepad, and the touch thumbstick all feed these), then set:
	  Chassis.Move  (LinearVelocity, horizontal plane) → forward speed, no side-slip
	  Chassis.Turn  (AngularVelocity)                  → yaw, plus a small push to stay upright
	It's an arcade model on purpose: easy to drive on phones, no wheel physics to tune.

	On phones we also show big GAS / PRENO pedals on the right while you drive: steer with
	the thumbstick on the left, hold the pedals with your right thumb. Jump (or "Baba")
	gets you out.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local CarDrive = {}

local ACCEL = 28 -- studs/s² when pressing the gas
local BRAKE = 70 -- when pressing the opposite way
local COAST = 14 -- when letting go
local REVERSE_FRACTION = 0.4
local UPRIGHT = 4

local speed = 0
local currentSeat: VehicleSeat? = nil

-- touch pedals: +1 while GAS is held, -1 while PRENO is held
local pedal = 0
local pedalGui: Frame? = nil

local function approach(value: number, target: number, rate: number): number
	if value < target then
		return math.min(target, value + rate)
	end
	return math.max(target, value - rate)
end

local function step(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or not seat:IsA("VehicleSeat") or seat.Name ~= "DriveSeat" then
		currentSeat = nil
		speed = 0
		pedal = 0
		if pedalGui then
			pedalGui.Visible = false
		end
		return
	end
	if pedalGui then
		pedalGui.Visible = true
	end
	local car = seat.Parent :: Model
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	local move = chassis and chassis:FindFirstChild("Move") :: LinearVelocity?
	local turn = chassis and chassis:FindFirstChild("Turn") :: AngularVelocity?
	if not chassis or not move or not turn or car:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end
	if currentSeat ~= seat then
		currentSeat = seat
		speed = 0
	end

	local maxSpeed = car:GetAttribute("MaxSpeed") or 50
	local turnRate = car:GetAttribute("TurnRate") or 1.7
	local throttle = if pedal ~= 0 then pedal else seat.ThrottleFloat
	local steer = seat.SteerFloat

	local target = if throttle >= 0 then throttle * maxSpeed else throttle * maxSpeed * REVERSE_FRACTION
	local rate = if throttle == 0 then COAST
		elseif (throttle > 0 and speed < 0) or (throttle < 0 and speed > 0) then BRAKE
		else ACCEL
	speed = approach(speed, target, rate * dt)

	local look = chassis.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 1e-3 then
		flat = flat.Unit
	end
	local velocity = flat * speed
	move.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)

	-- steer more at speed, and flip when reversing (like a real car)
	local grip = math.clamp(math.abs(speed) / 12, 0, 1)
	local direction = if speed >= 0 then 1 else -1
	local yaw = -steer * turnRate * grip * direction
	local up = chassis.CFrame.UpVector
	local correction = up:Cross(Vector3.yAxis) * UPRIGHT
	turn.AngularVelocity = Vector3.new(correction.X, yaw, correction.Z)
end

local function holdButton(parent: Instance, text: string, color: Color3, size: UDim2, position: UDim2, value: number, Theme)
	local b = Theme.button({
		Text = text,
		Font = Theme.fontTitle,
		TextSize = 20,
		BackgroundColor3 = color,
		BackgroundTransparency = 0.15,
		Size = size,
		AnchorPoint = Vector2.new(1, 1),
		Position = position,
		Parent = parent,
	})
	Theme.stroke(Color3.new(1, 1, 1), 2).Parent = b
	-- remember which fingers are pressing; release when that finger lifts anywhere on the
	-- screen (sliding off the button must not leave the gas stuck on)
	local pressing: { [InputObject]: boolean } = {}
	local function release(input: InputObject)
		if pressing[input] then
			pressing[input] = nil
			if next(pressing) == nil and pedal == value then
				pedal = 0
			end
		end
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressing[input] = true
			pedal = value
		end
	end)
	b.InputEnded:Connect(release)
	UserInputService.InputEnded:Connect(release)
	UserInputService.TouchEnded:Connect(release)
	return b
end

local function buildPedals(gui: ScreenGui)
	local Theme = require(script.Parent.UI.Theme)
	-- bottom-right, just left of Roblox's jump button and below the side-button grid,
	-- away from the thumbstick on the left
	local holder = Theme.create("Frame", {
		Name = "CarPedals",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(230, 120),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -130, 1, -10),
		Visible = false,
		Parent = gui,
	})
	holdButton(holder, "▲\nGAS", Color3.fromRGB(40, 150, 80), UDim2.fromOffset(110, 110), UDim2.new(1, 0, 1, 0), 1, Theme)
	holdButton(holder, "▼\nPRENO", Theme.red, UDim2.fromOffset(100, 84), UDim2.new(1, -120, 1, 0), -1, Theme)
	local exit = Theme.button({
		Text = "🚪 Baba",
		TextSize = 15,
		Size = UDim2.fromOffset(100, 30),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -120, 1, -90),
		Parent = holder,
	})
	exit.Activated:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Sit = false
			humanoid.Jump = true
		end
	end)
	pedalGui = holder
end

function CarDrive.init(gui: ScreenGui?)
	if gui and UserInputService.TouchEnabled then
		buildPedals(gui)
	end
	RunService.Heartbeat:Connect(step)
end

return CarDrive

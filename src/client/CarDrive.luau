--[[
	CarDrive — drives your car while you sit in its DriveSeat.

	The server gives the driver network ownership of the car, so this client
	simulates it. Each frame we read the VehicleSeat's throttle/steer (keyboard
	W/S/A/D, gamepad, and the touch thumbstick all feed these), then set:
	  Chassis.Move  (LinearVelocity, horizontal plane) → forward speed, no side-slip
	  Chassis.Turn  (AngularVelocity)                  → yaw, plus a small push to stay upright
	It's an arcade model on purpose: easy to drive on phones, no wheel physics to tune.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local CarDrive = {}

local ACCEL = 28 -- studs/s² when pressing the gas
local BRAKE = 70 -- when pressing the opposite way
local COAST = 14 -- when letting go
local REVERSE_FRACTION = 0.4
local UPRIGHT = 4

local speed = 0
local currentSeat: VehicleSeat? = nil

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
		return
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
	local throttle = seat.ThrottleFloat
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

function CarDrive.init()
	RunService.Heartbeat:Connect(step)
end

return CarDrive

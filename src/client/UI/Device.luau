--[[
	Device — tells the UI whether we're on a phone/tablet and helps it fit small screens.

	  Device.isTouch()   true on phones and tablets (touch screen, no mouse)
	  Device.isSmall()   true when the usable screen is short (most phones in landscape)
	  Device.usable()    screen size minus Roblox's top bar, in UI points
	  Device.fit(panel)  adds a UIScale that shrinks a fixed-size panel to fit the screen,
	                     and keeps it fitted when the phone rotates
	  Device.textSize(n) bumps tiny text up on touch screens so it stays readable

	Phones in landscape are about 650–930 points wide and 300–430 tall, so anything
	taller than ~320 points must shrink or scroll.
]]

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Device = {}

local SMALL_HEIGHT = 520 -- usable height below this counts as a small (phone) screen
local MIN_TOUCH_TEXT = 15 -- smallest text size on touch screens, before any panel scaling

function Device.isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

function Device.usable(): Vector2
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local inset = GuiService:GetGuiInset()
	return Vector2.new(view.X, math.max(200, view.Y - inset.Y))
end

function Device.isSmall(): boolean
	local size = Device.usable()
	return size.Y < SMALL_HEIGHT or size.X < 700
end

function Device.textSize(size: number): number
	if Device.isTouch() and size < MIN_TOUCH_TEXT then
		return MIN_TOUCH_TEXT
	end
	return size
end

-- Shrink `panel` (fixed offset size) so it fits the usable screen with a margin.
-- reserveY keeps room for other UI (e.g. the action bar). minScale stops it from
-- getting unreadably small; past that the panel may run off-screen slightly.
function Device.fit(panel: GuiObject, opts: { marginX: number?, marginY: number?, reserveY: number?, minScale: number?, maxScale: number? }?): UIScale
	local o = opts or {}
	local uiScale = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	uiScale.Parent = panel
	local function rescale()
		local size = Device.usable()
		local w, h = panel.Size.X.Offset, panel.Size.Y.Offset
		if w <= 0 or h <= 0 then
			return
		end
		local sx = (size.X - (o.marginX or 16)) / w
		local sy = (size.Y - (o.marginY or 16) - (o.reserveY or 0)) / h
		uiScale.Scale = math.clamp(math.min(sx, sy), o.minScale or 0.5, o.maxScale or 1)
	end
	rescale()
	local camera = workspace.CurrentCamera
	if camera then
		local conn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
		panel.Destroying:Connect(function()
			conn:Disconnect()
		end)
	end
	panel:GetPropertyChangedSignal("Size"):Connect(rescale)
	return uiScale
end

return Device

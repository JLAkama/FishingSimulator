-- Messages temporaires en haut de l'écran
local TweenService = game:GetService("TweenService")
local UIKit = require(script.Parent.UIKit)

local Notifications = {}

local container

local COLORS = {
	info = UIKit.Colors.Accent,
	success = UIKit.Colors.Green,
	error = UIKit.Colors.Red,
	rare = UIKit.Colors.Purple,
	boss = Color3.fromRGB(255, 120, 30),
}

function Notifications.Init(screenGui)
	container = UIKit.new("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.new(0, 460, 0, 300),
		BackgroundTransparency = 1,
		Parent = screenGui,
	}, { UIKit.List(6, nil, Enum.HorizontalAlignment.Center) })
end

function Notifications.Show(text, kind)
	if not container then
		return
	end
	local color = COLORS[kind] or COLORS.info
	local frame = UIKit.new("Frame", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = UIKit.Colors.Bg,
		BackgroundTransparency = 0.15,
		LayoutOrder = -os.clock() * 1000,
		Parent = container,
	}, { UIKit.Corner(8), UIKit.Stroke(color, 2) })
	local label = UIKit.new("TextLabel", {
		Size = UDim2.new(1, -16, 1, -8),
		Position = UDim2.fromOffset(8, 4),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.5),
		Parent = frame,
	}, { UIKit.TextSize(20), UIKit.TextStroke(1) })

	-- 5 messages max
	local items = {}
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Frame") then
			table.insert(items, child)
		end
	end
	if #items > 5 then
		table.sort(items, function(a, b)
			return a.LayoutOrder > b.LayoutOrder
		end)
		items[1]:Destroy()
	end

	task.delay(3.5, function()
		if frame.Parent then
			local info = TweenInfo.new(0.4)
			TweenService:Create(frame, info, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(label, info, { TextTransparency = 1 }):Play()
			task.wait(0.4)
			frame:Destroy()
		end
	end)
end

return Notifications

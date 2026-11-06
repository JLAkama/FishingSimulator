-- Petits utilitaires pour construire l'interface en code
local TweenService = game:GetService("TweenService")

local UIKit = {}

UIKit.Colors = {
	Bg = Color3.fromRGB(18, 26, 42),
	Panel = Color3.fromRGB(28, 40, 64),
	Row = Color3.fromRGB(38, 54, 84),
	Accent = Color3.fromRGB(60, 160, 255),
	Green = Color3.fromRGB(70, 200, 110),
	Red = Color3.fromRGB(225, 70, 70),
	Gold = Color3.fromRGB(255, 205, 60),
	Purple = Color3.fromRGB(170, 100, 255),
	Gray = Color3.fromRGB(90, 100, 120),
	Text = Color3.fromRGB(240, 245, 255),
	Sub = Color3.fromRGB(165, 180, 210),
}

function UIKit.new(className, props, children)
	local obj = Instance.new(className)
	if obj:IsA("GuiObject") then
		obj.BorderSizePixel = 0
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		obj.Font = Enum.Font.GothamBold
		obj.TextColor3 = UIKit.Colors.Text
		obj.TextScaled = true
	end
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			obj[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = obj
	end
	obj.Parent = parent
	return obj
end

function UIKit.Corner(radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	return c
end

function UIKit.Stroke(color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.new(0, 0, 0)
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return s
end

function UIKit.TextStroke(thickness)
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(0, 0, 0)
	s.Thickness = thickness or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	return s
end

function UIKit.Padding(px)
	local p = Instance.new("UIPadding")
	local u = UDim.new(0, px)
	p.PaddingTop, p.PaddingBottom, p.PaddingLeft, p.PaddingRight = u, u, u, u
	return p
end

function UIKit.List(padding, direction, align)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, padding or 6)
	l.FillDirection = direction or Enum.FillDirection.Vertical
	l.SortOrder = Enum.SortOrder.LayoutOrder
	if align then
		l.HorizontalAlignment = align
	end
	return l
end

function UIKit.TextSize(max)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max or 22
	return c
end

-- Bouton avec petit effet au survol
function UIKit.Button(props, onClick)
	local color = props.BackgroundColor3 or UIKit.Colors.Accent
	local maxText = props.MaxText or 20
	props.MaxText = nil
	local button = UIKit.new("TextButton", props, {
		UIKit.Corner(8),
		UIKit.Stroke(Color3.new(0, 0, 0), 1.5),
		UIKit.TextStroke(1),
		UIKit.TextSize(maxText),
	})
	button.AutoButtonColor = false
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.1), { BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.15) }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.1), { BackgroundColor3 = color }):Play()
	end)
	if onClick then
		button.Activated:Connect(onClick)
	end
	return button
end

function UIKit.Clear(container)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

return UIKit

-- Mode de contrôle actuel du joueur : "Gamepad" (console / manette), "Touch" (mobile) ou "Keyboard"
-- Basé sur le dernier type d'entrée utilisé ; Changed se déclenche quand le mode change.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local InputMode = {}

local changed = Instance.new("BindableEvent")
InputMode.Changed = changed.Event

local function modeFor(inputType)
	if inputType.Name:sub(1, 7) == "Gamepad" then
		return "Gamepad"
	elseif inputType == Enum.UserInputType.Touch then
		return "Touch"
	elseif inputType == Enum.UserInputType.Keyboard or inputType.Name:sub(1, 5) == "Mouse" then
		return "Keyboard"
	end
	return nil
end

local function initialMode()
	if GuiService:IsTenFootInterface() then
		return "Gamepad" -- console (Xbox / PlayStation)
	end
	local last = modeFor(UserInputService:GetLastInputType())
	if last then
		return last
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Touch"
	end
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Gamepad"
	end
	return "Keyboard"
end

InputMode.Current = initialMode()

UserInputService.LastInputTypeChanged:Connect(function(inputType)
	local mode = modeFor(inputType)
	if mode and mode ~= InputMode.Current then
		InputMode.Current = mode
		changed:Fire(mode)
	end
end)

function InputMode.IsGamepad()
	return InputMode.Current == "Gamepad"
end

function InputMode.IsTouch()
	return InputMode.Current == "Touch"
end

-- Choisit un texte selon le mode : InputMode.Text({ Keyboard = "...", Gamepad = "...", Touch = "..." })
function InputMode.Text(variants)
	return variants[InputMode.Current] or variants.Keyboard
end

return InputMode

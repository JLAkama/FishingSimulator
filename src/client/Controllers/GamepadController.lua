--[[
	Commandes manette (Xbox / PlayStation / manette sur PC) :
	  Croix ↑ : Sac        Croix → : Cannes       Croix ↓ : Bateaux      Croix ← : Voyage
	  View / Share (Select) : naviguer dans le menu de tuiles (puis A pour ouvrir)
	  B : fermer la fenêtre ouverte / quitter la navigation
	Le reste est géré ailleurs : R2 = utiliser l'outil (lancer / attaquer), A ou R2 = mini-jeu,
	L1 / R1 = changer d'outil, L3 = courir, X = parler / ouvrir un coffre, Y = appeler son bateau dans l'eau.
]]
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(script.Parent.Parent.UI.UIKit)
local Panels = require(script.Parent.Parent.UI.Panels)
local HUD = require(script.Parent.Parent.UI.HUD)
local InputMode = require(script.Parent.InputMode)
local FishingController = require(script.Parent.FishingController)

local GamepadController = {}

local SHORTCUTS = {
	[Enum.KeyCode.DPadUp] = "Inventory",
	[Enum.KeyCode.DPadRight] = "Rods",
	[Enum.KeyCode.DPadDown] = "Boats",
	[Enum.KeyCode.DPadLeft] = "Travel",
}

local hint

local function buildHint(screenGui)
	hint = UIKit.new("TextLabel", {
		Name = "GamepadHint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
		Size = UDim2.fromOffset(660, 26),
		BackgroundColor3 = UIKit.Colors.Bg,
		BackgroundTransparency = 0.35,
		Font = Enum.Font.GothamBold,
		TextScaled = false,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "  🎮  ↑ Sac   → Cannes   ↓ Bateaux   ← Voyage   •   View : menu (❓ AIDE = tuto)   •   B : fermer",
		Visible = InputMode.IsGamepad(),
		Parent = screenGui,
	}, { UIKit.Corner(8) })
	InputMode.Changed:Connect(function()
		hint.Visible = InputMode.IsGamepad()
	end)
end

function GamepadController.Init(screenGui, openPanel)
	-- on gère nous-mêmes la touche View/Select (navigation dans le menu de tuiles)
	pcall(function()
		GuiService.AutoSelectGuiEnabled = false
	end)
	buildHint(screenGui)

	UserInputService.InputBegan:Connect(function(input, processed)
		local key = input.KeyCode
		-- B : fermer une fenêtre / sortir de la navigation
		if key == Enum.KeyCode.ButtonB then
			if Panels.IsOpen() then
				Panels.Close()
			elseif GuiService.SelectedObject then
				GuiService.SelectedObject = nil
			end
			return
		end
		-- View / Select : entrer / sortir du menu de tuiles
		if key == Enum.KeyCode.ButtonSelect then
			if GuiService.SelectedObject then
				GuiService.SelectedObject = nil
			elseif HUD.Tiles[1] then
				GuiService.SelectedObject = HUD.Tiles[1]
			end
			return
		end
		-- raccourcis à la croix (seulement hors navigation et hors pêche)
		local panel = SHORTCUTS[key]
		if panel and not processed and not GuiService.SelectedObject and not FishingController.IsBusy() then
			openPanel(panel)
		end
	end)
end

return GamepadController

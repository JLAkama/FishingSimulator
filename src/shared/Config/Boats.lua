-- Bateaux pilotables
-- Speed : vitesse max (studs/s) ; Turn : vitesse de rotation (rad/s) ; Seats : places (pilote compris)
local Boats = {}

Boats.Order = { "Rowboat", "FishingBoat", "Speedboat", "Sailboat", "PirateShip", "Yacht" }

local function boat(name, level, price, speed, turn, seats, color)
	return { Name = name, Level = level, Price = price, Speed = speed, Turn = turn, Seats = seats, Color = color }
end

Boats.List = {
	Rowboat = boat("Barque", 1, 0, 26, 1.2, 2, Color3.fromRGB(150, 100, 60)),
	FishingBoat = boat("Bateau de Pêche", 5, 2500, 38, 1.0, 3, Color3.fromRGB(60, 120, 200)),
	Speedboat = boat("Hors-bord", 15, 15000, 72, 1.5, 2, Color3.fromRGB(230, 60, 50)),
	Sailboat = boat("Voilier", 30, 60000, 56, 0.85, 4, Color3.fromRGB(245, 245, 245)),
	PirateShip = boat("Navire Pirate", 50, 250000, 62, 0.65, 6, Color3.fromRGB(70, 45, 30)),
	Yacht = boat("Yacht de Luxe", 75, 1000000, 88, 0.95, 6, Color3.fromRGB(250, 250, 255)),
}

for id, b in pairs(Boats.List) do
	b.Id = id
end

function Boats.Get(id)
	return Boats.List[id] or Boats.List.Rowboat
end

return Boats

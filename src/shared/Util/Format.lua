local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 1234567 -> "1.23M"
function Format.Number(n)
	n = tonumber(n) or 0
	if math.abs(n) < 1000 then
		return tostring(math.floor(n))
	end
	local i = 1
	while math.abs(n) >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	local s = (string.format("%.2f", n):gsub("%.?0+$", ""))
	return s .. SUFFIXES[i]
end

-- 125 -> "2:05", 3725 -> "1:02:05"
function Format.Time(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h = math.floor(seconds / 3600)
	local m = math.floor(seconds % 3600 / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

function Format.Weight(kg)
	return string.format("%.2f kg", kg or 0)
end

function Format.Mult(x)
	return "x" .. (string.format("%.2f", x):gsub("%.?0+$", ""))
end

return Format

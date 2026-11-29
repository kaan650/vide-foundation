local getThumbTravel = require("./getThumbTravel")

--- The offset, as a fraction of the track, from a thumb's fraction to its knob center. Each thumb travels the track
--- minus the other thumbs' knobs, so thumbs at the same value sit edge to edge while the first and last still reach
--- a single thumb's endpoints.
local function getThumbOffset(
	fraction: number,
	index: number,
	count: number,
	knobFraction: number,
	isContained: boolean?
): number
	if getThumbTravel(count, knobFraction, isContained) == nil then
		return 0
	end
	if isContained then
		return (index - 0.5 - fraction * count) * knobFraction
	end
	return (index - 1 - fraction * (count - 1)) * knobFraction
end

return getThumbOffset

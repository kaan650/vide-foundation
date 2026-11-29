local getStepGridPosition = require("./getStepGridPosition")

--- The value scrubbed from `startingValue` by `travel` pixels, `sensitivity` increments per pixel. With a step it lands
--- on the grid `range.Min + n * step`, and the first increment moves an off-grid start to the adjacent grid line in
--- the direction of travel; without one each increment adds 1. Clamped to `range`.
local function calculateInputSliderValue(
	startingValue: number,
	travel: number,
	sensitivity: number,
	step: number?,
	range: NumberRange
): number
	--* Truncated toward zero, so leftward travel needs as many pixels per increment as rightward travel.
	local increments = travel * sensitivity
	local steps = math.sign(increments) * math.floor(math.abs(increments))
	if steps == 0 then
		return math.clamp(startingValue, range.Min, range.Max)
	end

	local value = startingValue + steps
	if step ~= nil then
		local position = getStepGridPosition(startingValue, step, range)
		local gridLine = if steps > 0 then math.floor(position) else math.ceil(position)
		value = range.Min + (gridLine + steps) * step
	end

	return math.clamp(value, range.Min, range.Max)
end

return calculateInputSliderValue

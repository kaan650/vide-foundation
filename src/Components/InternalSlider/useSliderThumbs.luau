local calculateSliderStepValue = require("../Slider/calculateSliderStepValue")
local calculateSliderValueFraction = require("../Slider/calculateSliderValueFraction")
local getThumbOffset = require("./ThumbLayout/getThumbOffset")
local toThumbFraction = require("./ThumbLayout/toThumbFraction")
local toThumbTrackFraction = require("./ThumbLayout/toThumbTrackFraction")

local MIN_GAP_FRACTION = 0.01
local GRID_TOLERANCE = 1e-6

export type InternalSliderThumbConfig = {
	value: () -> number,
	testId: string,
}

export type SliderThumbsProps = {
	thumbs: { InternalSliderThumbConfig },
	range: () -> NumberRange,
	step: () -> number?,
	onValueChanged: (thumbIndex: number, newValue: number) -> (),
	-- The knob's size over the track's size on each axis.
	knobScale: () -> Vector2,
	-- The same ratio read from the current layout, for pointer input that lands before `knobScale` catches up.
	getKnobScale: () -> Vector2,
	isVertical: () -> boolean,
	isContained: () -> boolean,
}

-- The frame from the first knob center to the last along the value axis, spanning the cross axis.
export type ThumbSpan = {
	Position: UDim2,
	Size: UDim2,
}

export type SliderThumbs = {
	fractions: { () -> number },
	-- Where each knob center sits for pointer input, as a fraction of the track.
	trackFractions: { () -> number },
	positions: { () -> UDim2 },
	span: () -> ThumbSpan,
	toFraction: (value: number) -> number,
	valueFromFraction: (fraction: number) -> number,
	clampToNeighbors: (index: number, value: number) -> number,
	updateThumbValue: (index: number, newValue: number) -> (),
	seekThumb: (index: number, fraction: number) -> (),
	getThumbTrackFraction: (index: number) -> number,
	seekThumbToTrackFraction: (index: number, trackFraction: number) -> (),
}

local function getKnobFraction(knobScale: Vector2, isVertical: boolean): number
	return if isVertical then knobScale.Y else knobScale.X
end

--- Value and layout math for the thumbs of an InternalSlider. The callbacks read the latest props when called.
local function useSliderThumbs(props: SliderThumbsProps): SliderThumbs
	local thumbs = props.thumbs
	local thumbCount = #thumbs

	local function toFraction(value: number): number
		return calculateSliderValueFraction(value, props.range())
	end

	local function valueFromFraction(fraction: number): number
		local range = props.range()
		local step = props.step()
		local rawValue = range.Min + fraction * (range.Max - range.Min)
		return if step then calculateSliderStepValue(rawValue, step, range) else rawValue
	end

	--* The nearest grid position at or past `value` in `direction`, so a gap bound past an off-grid neighbor still
	--* lands on the grid.
	local function getGridBound(value: number, direction: number): number
		local step = props.step()
		if not step or step <= 0 then
			return value
		end
		local min = props.range().Min
		local position = (value - min) / step
		local tolerance = GRID_TOLERANCE * math.max(1, math.abs(position))
		local stepCount = if direction > 0 then math.ceil(position - tolerance) else math.floor(position + tolerance)
		return min + stepCount * step
	end

	--* Interaction keeps neighbors at least one step apart, or 1% of the range without a step. A thumb that is
	--* already closer (a controlled value) holds its position instead of moving closer or being pushed apart.
	local function clampToNeighbors(index: number, value: number): number
		local step = props.step()
		local range = props.range()
		local minGap = if step and step > 0 then step else MIN_GAP_FRACTION * (range.Max - range.Min)
		local current = thumbs[index].value()
		local clampedValue = value
		if index > 1 then
			local neighbor = thumbs[index - 1].value()
			clampedValue = math.max(clampedValue, neighbor, math.min(getGridBound(neighbor + minGap, 1), current))
		end
		if index < thumbCount then
			local neighbor = thumbs[index + 1].value()
			clampedValue = math.min(clampedValue, neighbor, math.max(getGridBound(neighbor - minGap, -1), current))
		end
		return clampedValue
	end

	local function updateThumbValue(index: number, newValue: number)
		if newValue ~= thumbs[index].value() then
			props.onValueChanged(index, newValue)
		end
	end

	local function seekThumb(index: number, fraction: number)
		updateThumbValue(index, clampToNeighbors(index, valueFromFraction(math.clamp(fraction, 0, 1))))
	end

	local fractions: { () -> number } = {}
	for index, thumb in thumbs do
		fractions[index] = function()
			return toFraction(thumb.value())
		end
	end

	local function getThumbTrackFraction(index: number): number
		return toThumbTrackFraction(
			fractions[index](),
			index,
			thumbCount,
			getKnobFraction(props.getKnobScale(), props.isVertical())
		)
	end

	local function seekThumbToTrackFraction(index: number, trackFraction: number)
		local knobFraction = getKnobFraction(props.getKnobScale(), props.isVertical())
		seekThumb(index, toThumbFraction(trackFraction, index, thumbCount, knobFraction))
	end

	local trackFractions: { () -> number } = {}
	for index = 1, thumbCount do
		trackFractions[index] = function()
			return toThumbTrackFraction(
				fractions[index](),
				index,
				thumbCount,
				getKnobFraction(props.knobScale(), props.isVertical())
			)
		end
	end

	local function knobCenter(index: number): number
		local fraction = fractions[index]()
		local knobFraction = getKnobFraction(props.knobScale(), props.isVertical())
		return fraction + getThumbOffset(fraction, index, thumbCount, knobFraction, props.isContained())
	end

	--* Knob positions stay in track scale, so a UIScale ancestor scales them once, along with the track.
	local positions: { () -> UDim2 } = {}
	for index = 1, thumbCount do
		positions[index] = function()
			local center = knobCenter(index)
			return if props.isVertical() then UDim2.fromScale(0.5, 1 - center) else UDim2.fromScale(center, 0.5)
		end
	end

	local function span(): ThumbSpan
		local firstCenter = knobCenter(1)
		local lastCenter = knobCenter(thumbCount)
		local extent = lastCenter - firstCenter
		return if props.isVertical()
			then {
				Position = UDim2.fromScale(0, 1 - lastCenter),
				Size = UDim2.fromScale(1, extent),
			}
			else {
				Position = UDim2.fromScale(firstCenter, 0),
				Size = UDim2.fromScale(extent, 1),
			}
	end

	return {
		fractions = fractions,
		trackFractions = trackFractions,
		positions = positions,
		span = span,
		toFraction = toFraction,
		valueFromFraction = valueFromFraction,
		clampToNeighbors = clampToNeighbors,
		updateThumbValue = updateThumbValue,
		seekThumb = seekThumb,
		getThumbTrackFraction = getThumbTrackFraction,
		seekThumbToTrackFraction = seekThumbToTrackFraction,
	}
end

return useSliderThumbs

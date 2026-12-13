local Value = require("../../Utility/Value")
local View = require("../View")
local calculateSliderValueFraction = require("./calculateSliderValueFraction")
local useSliderThumbs = require("./useSliderThumbs")
local useSliderVariants = require("./useSliderVariants")

type SliderBarVariant = useSliderVariants.SliderBarVariant
type SliderFillVariant = useSliderVariants.SliderFillVariant
type ThumbSpan = useSliderThumbs.ThumbSpan

export type SliderTrackProps = {
	bar: () -> SliderBarVariant,
	fill: () -> SliderFillVariant,
	-- A range slider fills between its thumbs. A single slider fills from the left, or the bottom when vertical, to
	-- `singleValue`. Fixed for the life of the track.
	isRange: boolean,
	thumbSpan: () -> ThumbSpan,
	singleValue: () -> number,
	range: () -> NumberRange,
	isVertical: () -> boolean,
	testId: string,
}

--- The default bar and fill drawn beneath a slider's thumbs.
local function SliderTrack(props: SliderTrackProps): GuiObject
	local function fillTag(): string
		return props.fill().tag
	end

	local fill: GuiObject
	if props.isRange then
		fill = View({
			tag = fillTag,
			Position = function()
				return props.thumbSpan().Position
			end,
			Size = function()
				return props.thumbSpan().Size
			end,
			testId = `{props.testId}--fill`,
		})
	else
		fill = View({
			tag = fillTag,
			Size = function()
				local fraction = calculateSliderValueFraction(props.singleValue(), props.range())
				return if props.isVertical() then UDim2.fromScale(1, fraction) else UDim2.fromScale(fraction, 1)
			end,
			testId = `{props.testId}--fill`,
			children = {
				Value.bindProperty("AnchorPoint", function(): Vector2?
					return if props.isVertical() then Vector2.new(0, 1) else nil
				end),
				Value.bindProperty("Position", function(): UDim2?
					return if props.isVertical() then UDim2.fromScale(0, 1) else nil
				end),
			},
		})
	end
	fill.Name = "Fill"

	return View({
		tag = function()
			return props.bar().tag
		end,
		Size = function()
			local height = props.bar().height
			return if props.isVertical() then UDim2.new(0, height, 1, 0) else UDim2.new(1, 0, 0, height)
		end,
		testId = `{props.testId}--bar`,
		children = fill,
	})
end

return SliderTrack

local Vide = require("../../Packages/Vide")

local ColorNamespace = require("../../Enums/ColorNamespace")
local InputSize = require("../../Enums/InputSize")
local InternalSlider = require("../InternalSlider")
local Knob = require("../Knob")
local Orientation = require("../../Enums/Orientation")
local PresentationContext = require("../../Providers/Style/PresentationContext")
local SliderType = require("../../Enums/SliderType")
local SliderVariant = require("../../Enums/SliderVariant")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local Visibility = require("../../Enums/Visibility")
local blendTransparencies = require("../../Utility/blendTransparencies")
local calculateSliderValueFraction = require("../InternalSlider/calculateSliderValueFraction")
local named = require("../../Utility/named")
local useSliderVariants = require("../InternalSlider/useSliderVariants")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type InputSize = InputSize.InputSize
type Orientation = Orientation.Orientation
type SliderType = SliderType.SliderType
type SliderVariant = SliderVariant.SliderVariant
type Visibility = Visibility.Visibility
type ColorStyleValue = Types.ColorStyleValue
type Stroke = Types.Stroke
type Value<T> = Types.Value<T>

type CommonSliderProps = {
	-- Minimum and maximum values. Defaults to 0 to 1.
	range: Value<NumberRange>?,
	size: Value<InputSize>?,
	-- Length of the track: its width, or its height when vertical.
	width: Value<UDim>?,
	-- A vertical slider fills upward from the bottom.
	orientation: Value<Orientation>?,
	variant: Value<SliderVariant>?,
	isDisabled: Value<boolean>?,
	isContained: Value<boolean>?,
	knobVisibility: Value<Visibility>?,
	-- Replaces the default knob. A range slider has two, so it takes a function that builds one, called per thumb.
	knob: Types.Children?,
	step: Value<number?>?,

	onDragStarted: (() -> ())?,
	onDragEnded: (() -> ())?,
} & Types.CommonProps

export type SingleSliderProps = {
	type: typeof(SliderType.Single)?,
	value: Value<number>,
	onValueChanged: ((newValue: number) -> ())?,
} & CommonSliderProps

export type RangeSliderProps = {
	-- Fixed for the life of the slider.
	type: typeof(SliderType.Range),
	value: Value<NumberRange>,
	onValueChanged: ((newValue: NumberRange) -> ())?,
} & CommonSliderProps

--* One table type rather than `SingleSliderProps | RangeSliderProps`: the solver cannot check a table literal against
--* a union of intersections. Both narrower types are subtypes of it.
export type SliderProps = {
	-- `SliderType.Range` picks an interval with two thumbs. Fixed for the life of the slider.
	type: SliderType?,
	-- A number, or a NumberRange for a range slider.
	value: Value<number> | Value<NumberRange>,
	onValueChanged: ((newValue: any) -> ())?,
} & CommonSliderProps

local defaultProps = {
	range = NumberRange.new(0, 1),
	size = InputSize.Medium,
	width = UDim.new(1, 0),
	orientation = Orientation.Horizontal,
	variant = SliderVariant.Standard,
	isDisabled = false,
	isContained = false,
	knobVisibility = Visibility.Auto,
	testId = "--foundation-slider",
}

local IS_INVERSE: PresentationContext.PresentationContextValue = {
	isIconSize = false,
	colorNamespace = ColorNamespace.Inverse,
}

--- A track whose knob is dragged, pressed or (once captured with Enter or A) stepped with directional input to pick a
--- value in `range`; `SliderType.Range` picks an interval with two thumbs.
local function Slider(sliderProps: SliderProps): GuiObject
	local props = withDefaults(sliderProps, defaultProps)
	local isRange = props.type == SliderType.Range
	local testId: string = props.testId
	local tokens = useTokens()

	local function range(): NumberRange
		return Value.read(props.range)
	end
	local function isVertical(): boolean
		return Value.read(props.orientation) == Orientation.Vertical
	end
	local function singleValue(): number
		return Value.read(props.value) :: number
	end
	local function rangeValue(): NumberRange
		return Value.read(props.value) :: NumberRange
	end

	local variant = Vide.derive(function()
		return useSliderVariants(tokens(), Value.read(props.size), Value.read(props.variant))
	end)

	local thumbs: { InternalSlider.InternalSliderThumbConfig } = if isRange
		then {
			{
				value = function()
					return rangeValue().Min
				end,
				testId = `{testId}--min`,
			},
			{
				value = function()
					return rangeValue().Max
				end,
				testId = `{testId}--max`,
			},
		}
		else {
			{
				value = function()
					local current = range()
					return math.clamp(singleValue(), current.Min, current.Max)
				end,
				testId = `{testId}--thumb`,
			},
		}

	local function onValueChanged(thumbIndex: number, newValue: number)
		local callback = props.onValueChanged
		if not callback then
			return
		end
		if isRange then
			local current = Vide.untrack(rangeValue)
			callback(
				if thumbIndex == 1
					then NumberRange.new(newValue, current.Max)
					else NumberRange.new(current.Min, newValue)
			)
		else
			callback(newValue)
		end
	end

	local function renderThumb(thumbIndex: number, state: InternalSlider.ThumbRenderState): Types.Children?
		local customKnob = props.knob
		if customKnob ~= nil then
			--* React renders a lone child element under the key Children.
			if isRange then
				local built = if type(customKnob) == "function"
					then Vide.untrack(customKnob :: () -> any)
					else customKnob
				return named("Children", built)
			end
			local wrapper = View({
				tag = "size-0-0 auto-xy",
				Visible = state.isVisible,
				testId = `{testId}--custom-knob`,
				children = named("Children", customKnob),
			})
			wrapper.Name = "Children"
			return wrapper
		end

		local knob = PresentationContext.context(IS_INVERSE, function()
			return Knob({
				size = props.size,
				style = function(): ColorStyleValue
					local knobVariant = variant().knob
					if not state.isVisible() then
						return { Color3 = knobVariant.style.Color3, Transparency = 1 }
					elseif state.isDragging() then
						return knobVariant.dragStyle
					end
					return knobVariant.style
				end,
				stroke = function(): Stroke?
					local stroke = variant().knob.stroke
					if stroke == nil then
						return nil
					end
					local transparency = stroke.Transparency
					return {
						Color = stroke.Color,
						Thickness = stroke.Thickness,
						Transparency = blendTransparencies(
							if typeof(transparency) == "number" then transparency else nil,
							if state.isVisible() then 0 else 1
						),
					}
				end,
				hasShadow = function()
					return variant().knob.hasShadow ~= false
				end,
				testId = if isRange then `{thumbs[thumbIndex].testId}--knob` else `{testId}--knob`,
			})
		end)
		knob.Name = "Knob"
		return knob
	end

	local function renderTrack(thumbSpan: () -> InternalSlider.ThumbSpan): Types.Children?
		local function fillTag(): string
			return variant().fill.tag
		end

		local fill: GuiObject
		if isRange then
			fill = View({
				tag = fillTag,
				Position = function()
					return thumbSpan().Position
				end,
				Size = function()
					return thumbSpan().Size
				end,
				testId = `{testId}--fill`,
			})
		else
			fill = View({
				tag = fillTag,
				Size = function()
					local fraction = calculateSliderValueFraction(singleValue(), range())
					return if isVertical() then UDim2.fromScale(1, fraction) else UDim2.fromScale(fraction, 1)
				end,
				testId = `{testId}--fill`,
				children = {
					Value.bindProperty("AnchorPoint", function(): Vector2?
						return if isVertical() then Vector2.new(0, 1) else nil
					end),
					Value.bindProperty("Position", function(): UDim2?
						return if isVertical() then UDim2.fromScale(0, 1) else nil
					end),
				},
			})
		end
		fill.Name = "Fill"

		return View({
			tag = function()
				return variant().bar.tag
			end,
			Size = function()
				local height = variant().bar.height
				return if isVertical() then UDim2.new(0, height, 1, 0) else UDim2.new(1, 0, 0, height)
			end,
			testId = `{testId}--bar`,
			children = fill,
		})
	end

	return InternalSlider(withCommonProps(props, {
		thumbs = thumbs,
		onValueChanged = onValueChanged,
		renderThumb = renderThumb,
		renderTrack = renderTrack,
		range = props.range,
		step = props.step,
		size = props.size,
		width = props.width,
		orientation = props.orientation,
		isDisabled = props.isDisabled,
		isContained = props.isContained,
		knobVisibility = props.knobVisibility,
		onDragStarted = props.onDragStarted,
		onDragEnded = props.onDragEnded,
	}) :: any)
end

return Slider

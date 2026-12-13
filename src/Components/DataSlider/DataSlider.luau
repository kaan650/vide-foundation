local Vide = require("../../Packages/Vide")

local Constants = require("../../Constants")
local DataSliderAccessoryPlacement = require("../../Enums/DataSliderAccessoryPlacement")
local DataSliderAccessory = require("./DataSliderAccessory")
local IconSize = require("../../Enums/IconSize")
local InputSize = require("../../Enums/InputSize")
local InternalSlider = require("../InternalSlider")
local SliderKnob = require("../InternalSlider/SliderKnob")
local SliderTrack = require("../InternalSlider/SliderTrack")
local SliderType = require("../../Enums/SliderType")
local SliderVariant = require("../../Enums/SliderVariant")
local Text = require("../Text")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local Visibility = require("../../Enums/Visibility")
local getDataSliderAccessoryForm = require("./getDataSliderAccessoryForm")
local getKnobSize = require("../Knob/getKnobSize")
local named = require("../../Utility/named")
local useDataSliderAccessoryVariants = require("./useDataSliderAccessoryVariants")
local useIconSize = require("../../Utility/useIconSize")
local useScaledValue = require("../../Utility/useScaledValue")
local useSliderValue = require("../InternalSlider/useSliderValue")
local useSliderVariants = require("../InternalSlider/useSliderVariants")
local useTextSize = require("../../Utility/useTextSize")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type DataSliderAccessoryPlacement = DataSliderAccessoryPlacement.DataSliderAccessoryPlacement
type DataSliderAccessoryForm = getDataSliderAccessoryForm.DataSliderAccessoryForm
type MeasuredDataSliderAccessory = getDataSliderAccessoryForm.MeasuredDataSliderAccessory
type DataSliderAccessoryPosition = useDataSliderAccessoryVariants.DataSliderAccessoryPosition
type InputSize = InputSize.InputSize
type SliderType = SliderType.SliderType
type Visibility = Visibility.Visibility
type Value<T> = Types.Value<T>

local TEXT_MIN_TRACK_WIDTH = 200

export type DataSliderAccessory = {
	-- Text shown at the end of the track.
	text: string?,
	-- Icon shown at the end of the track, as a BuilderIcons name or `{ name, variant }`. When `text` is also set, the icon replaces it once the track is narrower than 200 px.
	icon: Types.IconConfig?,
}

type CommonDataSliderProps = {
	-- Text above the track. Not shown when `accessoryPlacement` is `Top`.
	label: Value<string?>?,
	-- Accessory at the start of the track.
	leading: Value<DataSliderAccessory?>?,
	-- Accessory at the end of the track.
	trailing: Value<DataSliderAccessory?>?,
	-- Where the accessories sit relative to the track. Defaults to `DataSliderAccessoryPlacement.Bottom`.
	accessoryPlacement: Value<DataSliderAccessoryPlacement>?,

	-- Minimum and maximum values of the slider. Defaults to `0`–`1`.
	range: Value<NumberRange>?,
	-- Step size for value changes. Values snap to `range.Min` plus a whole number of steps, then clamp to `range`, so the slider may not reach `range.Max` when the span isn't a multiple of `step`.
	step: Value<number?>?,
	-- Size of the track and knob. Defaults to `InputSize.Medium`.
	size: Value<InputSize>?,
	-- Width of the whole DataSlider, including `Sides` accessories. Defaults to fill (`UDim.new(1, 0)`).
	width: Value<UDim>?,
	-- When true, the slider does not accept input and the label and accessories dim with it. Defaults to `false`.
	isDisabled: Value<boolean>?,
	-- When true, draws a contained track treatment. Defaults to `false`.
	isContained: Value<boolean>?,
	-- When the knob is shown. Defaults to `Visibility.Auto`.
	knobVisibility: Value<Visibility>?,

	-- Called when a drag interaction starts.
	onDragStarted: (() -> ())?,
	-- Called when a drag interaction ends.
	onDragEnded: (() -> ())?,
} & Types.CommonProps

--* One table type rather than a union of single and range props, as Slider does: the solver cannot check a table
--* literal against a union of intersections.
export type DataSliderProps = {
	-- Whether the slider sets one value or a range. Defaults to `SliderType.Single`. `SliderType.Range` gives the slider a thumb for each end of the range. Fixed for the life of the slider.
	type: SliderType?,
	-- Current value of the slider: a number, or a NumberRange for a range slider.
	value: Value<number> | Value<NumberRange>,
	-- Called when the value changes, with a number or a NumberRange.
	onValueChanged: ((newValue: any) -> ())?,
} & CommonDataSliderProps

local defaultProps = {
	accessoryPlacement = DataSliderAccessoryPlacement.Bottom,
	range = NumberRange.new(0, 1),
	size = InputSize.Medium,
	width = UDim.new(1, 0),
	isDisabled = false,
	isContained = false,
	knobVisibility = Visibility.Auto,
	testId = "--foundation-data-slider",
}

local function hasContent(accessory: DataSliderAccessory?): boolean
	return accessory ~= nil and (accessory.text ~= nil or accessory.icon ~= nil)
end

--* Foundation fades a disabled part through a CanvasGroup. A View cannot change class, so a reactive `isDisabled`
--* always gets one.
local function getDisabledTransparency(isDisabled: Value<boolean>): Value<number>?
	if type(isDisabled) == "function" then
		return function()
			return if isDisabled() then Constants.DISABLED_TRANSPARENCY else 0
		end
	end
	return if isDisabled then Constants.DISABLED_TRANSPARENCY else nil
end

--- A Slider with an optional label above the track and a text or icon accessory at each end of it. Accessories trade
--- their text for their icon, then hide, as the track narrows.
local function DataSlider(dataSliderProps: DataSliderProps): GuiObject
	local props = withDefaults(dataSliderProps, defaultProps)
	local isRange = props.type == SliderType.Range
	local testId: string = props.testId
	local tokens = useTokens()

	local function placement(): DataSliderAccessoryPlacement
		return Value.read(props.accessoryPlacement)
	end
	local function isSides(): boolean
		return placement() == DataSliderAccessoryPlacement.Sides
	end
	local function range(): NumberRange
		return Value.read(props.range)
	end

	local variant = Vide.derive(function()
		return useSliderVariants(tokens(), Value.read(props.size), SliderVariant.Standard)
	end)
	local sliderValue = useSliderValue(props, range, testId)

	local getLeading: () -> DataSliderAccessory? = function()
		return Value.read(props.leading)
	end
	local getTrailing: () -> DataSliderAccessory? = function()
		return Value.read(props.trailing)
	end
	local leading = Vide.derive(function(): DataSliderAccessory?
		local accessory = getLeading()
		return if hasContent(accessory) then accessory else nil
	end)
	local trailing = Vide.derive(function(): DataSliderAccessory?
		local accessory = getTrailing()
		return if hasContent(accessory) then accessory else nil
	end)

	local function labelMediumFont(): Types.FontStyle
		return tokens().Typography.LabelMedium :: any
	end
	--* Only Sides accessories take width from the track, so only their text is measured.
	local leadingTextSize = useTextSize(function(): string?
		local accessory = getLeading()
		return if isSides() and accessory then accessory.text else nil
	end, labelMediumFont)
	local trailingTextSize = useTextSize(function(): string?
		local accessory = getTrailing()
		return if isSides() and accessory then accessory.text else nil
	end, labelMediumFont)
	local iconSize = useIconSize(IconSize.Medium, true)
	local textMinTrackWidth = useScaledValue(TEXT_MIN_TRACK_WIDTH)

	local rootWidth = Vide.source(nil :: number?)
	local getRootWidth: () -> number? = rootWidth
	--* The root's AbsoluteSize includes any UIScale above it, while text sizes, tokens and the thresholds are layout
	--* units. The InternalSlider is as tall as its knob, so its absolute height over the knob's layout height is the
	--* UIScale factor. Until the InternalSlider reports its size, this assumes no UIScale.
	local absoluteScale = Vide.source(1)

	local form = Vide.derive(function(): DataSliderAccessoryForm
		local width = getRootWidth()
		local accessories = { leading(), trailing() }
		local textSizes = { leadingTextSize(), trailingTextSize() }
		local measured: { MeasuredDataSliderAccessory } = {}
		for index = 1, 2 do
			local accessory = accessories[index]
			if accessory then
				local textSize = textSizes[index]
				table.insert(measured, {
					hasText = accessory.text ~= nil,
					hasIcon = accessory.icon ~= nil,
					textWidth = if textSize then textSize.X else nil,
				})
			end
		end
		if width == nil or #measured == 0 then
			return "Text"
		end

		local current = tokens()
		return getDataSliderAccessoryForm({
			width = width / absoluteScale(),
			textMinTrackWidth = textMinTrackWidth(),
			accessoryMinTrackWidth = current.Size.Size_3000,
			isSides = isSides(),
			gap = current.Gap.Small,
			iconWidth = iconSize().X.Offset,
			accessories = measured,
		})
	end)

	local function onRootSizeChanged(instance: GuiObject)
		rootWidth(instance.AbsoluteSize.X)
		if props.onAbsoluteSizeChanged then
			props.onAbsoluteSizeChanged(instance)
		end
	end

	local function onSliderSizeChanged(instance: GuiObject)
		local knobHeight = Vide.untrack(function()
			return getKnobSize(tokens(), Value.read(props.size)).Y.Offset
		end)
		if knobHeight > 0 and instance.AbsoluteSize.Y > 0 then
			absoluteScale(instance.AbsoluteSize.Y / knobHeight)
		end
	end

	local function renderThumb(thumbIndex: number, state: InternalSlider.ThumbRenderState): Types.Children?
		return SliderKnob({
			size = props.size,
			variant = function()
				return variant().knob
			end,
			isVisible = state.isVisible,
			isDragging = state.isDragging,
			testId = `{sliderValue.thumbs[thumbIndex].testId}--knob`,
		})
	end

	local function renderTrack(thumbSpan: () -> InternalSlider.ThumbSpan): Types.Children?
		return SliderTrack({
			bar = function()
				return variant().bar
			end,
			fill = function()
				return variant().fill
			end,
			isRange = isRange,
			thumbSpan = thumbSpan,
			singleValue = sliderValue.singleValue,
			range = range,
			isVertical = function()
				return false
			end,
			testId = testId,
		})
	end

	--* React remounts the slider when Sides moves it into or out of the track row; Vide builds it in each branch.
	local function slider(): GuiObject
		return InternalSlider({
			thumbs = sliderValue.thumbs,
			onValueChanged = sliderValue.onValueChanged,
			renderThumb = renderThumb,
			renderTrack = renderTrack,
			range = props.range,
			step = props.step,
			size = props.size,
			isDisabled = props.isDisabled,
			isContained = props.isContained,
			knobVisibility = props.knobVisibility,
			onDragStarted = props.onDragStarted,
			onDragEnded = props.onDragEnded,
			onAbsoluteSizeChanged = onSliderSizeChanged,
			LayoutOrder = 2,
			testId = `{testId}--slider`,
		})
	end

	local disabledTransparency = getDisabledTransparency(props.isDisabled)

	local function accessoryView(position: DataSliderAccessoryPosition)
		local accessory = if position == "Leading" then leading else trailing
		local isShown = Vide.derive(function(): boolean
			return accessory() ~= nil and form() ~= "Hidden"
		end)
		return Vide.show(isShown, function()
			local function icon(): Types.IconConfig?
				local current = accessory()
				return if current then current.icon else nil
			end
			return named(
				position,
				DataSliderAccessory({
					text = function(): string?
						local current = accessory()
						return if current then current.text else nil
					end,
					icon = function(): string?
						local current = icon()
						return if type(current) == "table" then current.name else current
					end,
					iconVariant = function()
						local current = icon()
						return if type(current) == "table" then current.variant else nil
					end,
					form = form,
					placement = placement,
					position = position,
					GroupTransparency = disabledTransparency,
					LayoutOrder = if position == "Leading" then 1 else 3,
					testId = `{testId}--{string.lower(position)}`,
				})
			)
		end)
	end

	local function hasLabel(): boolean
		local label = Value.read(props.label)
		return label ~= nil and label ~= "" and placement() ~= DataSliderAccessoryPlacement.Top
	end

	local function labelView(): GuiObject
		return named(
			"Label",
			View({
				tag = "size-full-0 auto-y padding-bottom-small",
				GroupTransparency = disabledTransparency,
				LayoutOrder = 1,
				testId = `{testId}--label-container`,
				children = named(
					"Text",
					Text({
						Text = function(): string
							return Value.read(props.label) or ""
						end,
						tag = "size-full-0 auto-y text-title-medium text-align-x-left text-truncate-end content-emphasis",
						testId = `{testId}--label`,
					})
				),
			})
		)
	end

	local track = Vide.switch(isSides)({
		[true] = function()
			return named(
				"Track",
				View({
					tag = "row align-y-center gap-small size-full-0 auto-y",
					LayoutOrder = 2,
					children = {
						accessoryView("Leading"),
						named(
							"Slider",
							View({
								tag = "fill auto-y",
								LayoutOrder = 2,
								children = named("Slider", slider()),
							})
						),
						accessoryView("Trailing"),
					},
				})
			)
		end,
		[false] = function()
			return named("Track", slider())
		end,
	})

	local function hasAccessoryRow(): boolean
		return not isSides() and ((leading() ~= nil or trailing() ~= nil) and form() ~= "Hidden")
	end

	local function accessoryRow(): GuiObject
		return named(
			"Accessories",
			View({
				tag = "row gap-xsmall size-full-0 auto-y",
				LayoutOrder = function()
					return if placement() == DataSliderAccessoryPlacement.Top then 1 else 3
				end,
				children = {
					accessoryView("Leading"),
					accessoryView("Trailing"),
				},
			})
		)
	end

	local rootProps = withCommonProps(props, {
		tag = "col gap-xsmall auto-y",
		Size = function()
			return UDim2.new(Value.read(props.width), UDim.new())
		end,
		children = {
			Vide.show(hasLabel, labelView),
			track,
			Vide.show(hasAccessoryRow, accessoryRow),
		},
	})
	rootProps.onAbsoluteSizeChanged = onRootSizeChanged

	return View(rootProps :: any)
end

return DataSlider

local Vide = require("../../Packages/Vide")

local Constants = require("../../Constants")
local CursorComponent = require("../../Providers/Cursor/CursorComponent")
local CursorType = require("../../Enums/CursorType")
local InputMode = require("../../Utility/Input/InputMode")
local InputSize = require("../../Enums/InputSize")
local Orientation = require("../../Enums/Orientation")
local PresentationContext = require("../../Providers/Style/PresentationContext")
local SliderThumb = require("../Slider/SliderThumb")
local StateLayerAffordance = require("../../Enums/StateLayerAffordance")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local Visibility = require("../../Enums/Visibility")
local create = require("../../Utility/create")
local getKnobSize = require("../Knob/getKnobSize")
local getKnobVisibility = require("./getKnobVisibility")
local named = require("../../Utility/named")
local useLastInputMode = require("../../Utility/Input/useLastInputMode")
local useSliderCapture = require("./useSliderCapture")
local useSliderPointerDrag = require("./useSliderPointerDrag")
local useSliderThumbs = require("./useSliderThumbs")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type InputSize = InputSize.InputSize
type Orientation = Orientation.Orientation
type Visibility = Visibility.Visibility
type Value<T> = Types.Value<T>

export type InternalSliderThumbConfig = useSliderThumbs.InternalSliderThumbConfig
export type ThumbSpan = useSliderThumbs.ThumbSpan

export type ThumbRenderState = {
	isVisible: () -> boolean,
	isDragging: () -> boolean,
}

export type InternalSliderProps = {
	-- Ordered from the start of the track to the end. Each thumb is bounded by its neighbors, so values must already
	-- be ascending. Interaction keeps neighbors at least one step apart, or 1% of the range without a step; values
	-- passed in render as given. Fixed for the life of the slider.
	thumbs: { InternalSliderThumbConfig },
	onValueChanged: (thumbIndex: number, newValue: number) -> (),
	-- Builds one thumb's knob, once, while the slider is created.
	renderThumb: (thumbIndex: number, state: ThumbRenderState) -> Types.Children?,
	-- Track visuals, drawn beneath the thumbs and spanning the full length.
	children: Types.Children?,
	-- Track visuals that follow the knobs. Takes precedence over `children`.
	renderTrack: ((thumbSpan: () -> ThumbSpan) -> Types.Children?)?,

	range: Value<NumberRange>?,
	step: Value<number?>?,
	size: Value<InputSize>?,
	width: Value<UDim>?,
	orientation: Value<Orientation>?,
	isDisabled: Value<boolean>?,
	isContained: Value<boolean>?,
	knobVisibility: Value<Visibility>?,

	onDragStarted: (() -> ())?,
	onDragEnded: (() -> ())?,
} & Types.CommonProps

local defaultProps = {
	range = NumberRange.new(0, 1),
	size = InputSize.Medium,
	width = UDim.new(1, 0),
	orientation = Orientation.Horizontal,
	isDisabled = false,
	isContained = false,
	knobVisibility = Visibility.Auto,
	testId = "--foundation-internal-slider",
}

--* The capture cursor is its own selection group, so directional input while captured cannot move off the knob onto
--* the focus target: the root group's Stop only blocks leaving the group.
local CAPTURED_SELECTION_GROUP: Types.SelectionGroup = {
	SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
	SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
	SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
	SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
}

local CENTER_ANCHOR = Vector2.new(0.5, 0.5)

local function noop() end

local function getFullBounds(): (number, number)
	return 0, 1
end

--- The track, thumbs, pointer drag and directional capture shared by Foundation's sliders. The caller draws the track
--- (`renderTrack` or `children`) and each knob (`renderThumb`).
local function InternalSlider(sliderProps: InternalSliderProps): GuiObject
	local props = withDefaults(sliderProps, defaultProps)
	local tokens = useTokens()
	local colorNamespace = PresentationContext.usePresentationContext().colorNamespace
	local lastInputMode = useLastInputMode()

	local rootRef: { current: GuiObject? } = { current = nil }

	local function range(): NumberRange
		return Value.read(props.range)
	end
	local function step(): number?
		return Value.read(props.step)
	end
	local function size(): InputSize
		return Value.read(props.size)
	end
	local function isDisabled(): boolean
		return Value.read(props.isDisabled) == true
	end
	local function isVertical(): boolean
		return Value.read(props.orientation) == Orientation.Vertical
	end
	local function isContained(): boolean
		return Value.read(props.isContained) == true
	end
	local function defaultKnobSize(): UDim2
		return getKnobSize(tokens(), size())
	end

	local initialKnobSize = Vide.untrack(defaultKnobSize)
	--* Measured against the track in absolute units, so the ratio holds under a UIScale ancestor.
	local knobAbsoluteSize = Vector2.new(initialKnobSize.X.Offset, initialKnobSize.Y.Offset)
	local function getKnobScale(): Vector2
		local root = rootRef.current
		if root and root.AbsoluteSize.X > 0 and root.AbsoluteSize.Y > 0 then
			return knobAbsoluteSize / root.AbsoluteSize
		end
		return Vector2.zero
	end
	local knobScale = Vide.source(Vector2.zero)
	local function updateKnobScale()
		knobScale(getKnobScale())
	end
	local function onThumbSizeChanged(instance: GuiObject)
		knobAbsoluteSize = instance.AbsoluteSize
		updateKnobScale()
	end
	local function onRootSizeChanged(instance: GuiObject)
		updateKnobScale()
		if props.onAbsoluteSizeChanged then
			props.onAbsoluteSizeChanged(instance)
		end
	end

	local sliderThumbs = useSliderThumbs({
		thumbs = props.thumbs,
		range = range,
		step = step,
		onValueChanged = props.onValueChanged,
		knobScale = knobScale,
		getKnobScale = getKnobScale,
		isVertical = isVertical,
		isContained = isContained,
	})

	local capture = useSliderCapture({
		thumbs = props.thumbs,
		rootRef = rootRef,
		range = range,
		step = step,
		isVertical = isVertical,
		isDisabled = isDisabled,
		lastInputMode = lastInputMode,
		updateThumbValue = sliderThumbs.updateThumbValue,
		clampToNeighbors = sliderThumbs.clampToNeighbors,
		onCaptureStarted = props.onDragStarted,
		onCaptureEnded = props.onDragEnded,
	})

	local pointerDrag = useSliderPointerDrag({
		thumbs = props.thumbs,
		rootRef = rootRef,
		isVertical = isVertical,
		getThumbTrackFraction = sliderThumbs.getThumbTrackFraction,
		seekThumbToTrackFraction = sliderThumbs.seekThumbToTrackFraction,
		setActiveIndex = capture.setActiveIndex,
		onDragStarted = props.onDragStarted,
		onDragEnded = props.onDragEnded,
	})

	local function isDirectionalInput(): boolean
		return lastInputMode() == InputMode.Directional and capture.isSelected()
	end
	--* The engine makes any parent of a UIDragDetector a selection target, so thumbs only carry one while the last
	--* input was not directional.
	local function isThumbDragEnabled(): boolean
		return lastInputMode() ~= InputMode.Directional
	end
	local isKnobVisible = Vide.derive(function(): boolean
		return getKnobVisibility({
			knobVisibility = Value.read(props.knobVisibility),
			controlState = capture.controlState(),
			isDisabled = isDisabled(),
			isSelected = capture.isSelected(),
			isDragging = pointerDrag.draggedIndex() ~= nil,
		})
	end)

	local focusTarget = View({
		Size = UDim2.fromScale(1, 1),
		stateLayer = {
			affordance = StateLayerAffordance.None,
		},
		cursor = function()
			return if capture.isCaptured() then CursorType.Invisible else nil
		end,
		onStateChanged = capture.onStateChanged,
		isDisabled = props.isDisabled,
		ZIndex = 0,
		testId = `{props.testId}--focus-target`,
		children = Vide.show(function()
			return not isDirectionalInput()
		end, function()
			return create("UIDragDetector")({
				Name = "DragDetector",
				DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
				DragStart = pointerDrag.onTrackDragStarted,
				DragContinue = pointerDrag.onTrackDrag,
				DragEnd = function()
					pointerDrag.onTrackDragEnded()
				end,
				SelectionModeDragSpeed = UDim2.new(),
				Enabled = function()
					return not isDisabled()
				end,
			})
		end),
	})
	focusTarget.Name = "FocusTarget"
	capture.focusTargetRef.current = focusTarget

	local selectionCursor = Vide.show(capture.isCaptured, function()
		local cursor = CursorComponent({
			cornerRadius = UDim.new(0.5, 0),
			offset = Vide.untrack(tokens).Padding.XSmall,
			borderWidth = Vide.untrack(tokens).Stroke.Thicker,
			colorNamespace = colorNamespace,
		})
		cursor.Name = "Cursor"
		local view = View({
			Size = function()
				local scale = knobScale()
				return UDim2.fromScale(scale.X, scale.Y)
			end,
			AnchorPoint = CENTER_ANCHOR,
			Position = function()
				return sliderThumbs.positions[capture.activeThumbIndex()]()
			end,
			ZIndex = 3,
			selection = { Selectable = true },
			selectionGroup = CAPTURED_SELECTION_GROUP,
			cursor = CursorType.Invisible,
			onStateChanged = noop,
			testId = `{props.testId}--selection-cursor`,
			children = cursor,
		})
		view.Name = "SelectionCursor"
		capture.captureTargetRef.current = view
		Vide.cleanup(function()
			if capture.captureTargetRef.current == view then
				capture.captureTargetRef.current = nil
			end
		end)
		return view
	end)

	local children: { any } = { focusTarget }
	local track = if props.renderTrack then props.renderTrack(sliderThumbs.span) else props.children
	if track ~= nil then
		--* React renders the track in a fragment keyed Track, which names a lone element.
		table.insert(children, named("Track", track))
	end
	table.insert(children, selectionCursor)

	for index, thumb in props.thumbs do
		local view = SliderThumb({
			track = function()
				return rootRef.current
			end,
			--* Drag moves arrive as track fractions, so the drag starts from one.
			fraction = sliderThumbs.trackFractions[index],
			isVertical = isVertical,
			AnchorPoint = CENTER_ANCHOR,
			Position = sliderThumbs.positions[index],
			Visible = isKnobVisible,
			isDisabled = isDisabled,
			isDragEnabled = isThumbDragEnabled,
			knob = props.renderThumb(index, {
				isVisible = isKnobVisible,
				isDragging = function()
					return pointerDrag.draggedIndex() == index
				end,
			}),
			onSeek = function(trackFraction: number)
				sliderThumbs.seekThumbToTrackFraction(index, trackFraction)
			end,
			getBounds = getFullBounds,
			onDragStarted = function()
				pointerDrag.onThumbDragStarted(index)
			end,
			onDragEnded = pointerDrag.onThumbDragEnded,
			onAbsoluteSizeChanged = onThumbSizeChanged,
			testId = thumb.testId,
		})
		view.Name = `Thumb{index}`
		table.insert(children, view)
	end

	local function captureBehavior(): Enum.SelectionBehavior
		return if capture.isCaptured() then Enum.SelectionBehavior.Stop else Enum.SelectionBehavior.Escape
	end

	--* Foundation makes a disabled slider a CanvasGroup. A source can enable it later, and the root cannot change
	--* class, so a reactive isDisabled always gets a CanvasGroup.
	local groupTransparency: Value<number>? = if type(props.isDisabled) == "function"
		then function()
			return if isDisabled() then Constants.DISABLED_TRANSPARENCY else 0
		end
		elseif props.isDisabled == true then Constants.DISABLED_TRANSPARENCY
		else nil

	local rootProps = withCommonProps(props, {
		Size = function()
			local thickness = UDim.new(0, defaultKnobSize().X.Offset)
			local width: UDim = Value.read(props.width)
			return if isVertical() then UDim2.new(thickness, width) else UDim2.new(width, thickness)
		end,
		GroupTransparency = groupTransparency,
		selectionGroup = {
			SelectionBehaviorLeft = captureBehavior,
			SelectionBehaviorRight = captureBehavior,
			SelectionBehaviorUp = captureBehavior,
			SelectionBehaviorDown = captureBehavior,
		},
		children = children,
	})
	rootProps.onAbsoluteSizeChanged = onRootSizeChanged

	local root = View(rootProps :: any)
	rootRef.current = root
	return root
end

return InternalSlider

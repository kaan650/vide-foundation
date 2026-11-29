local Vide = require("../../Packages/Vide")

local ControlState = require("../../Enums/ControlState")
local InputLabel = require("../InputLabel")
local InputLabelSize = require("../../Enums/InputLabelSize")
local InputMode = require("../../Utility/Input/InputMode")
local OnChangeCallbackReason = require("../../Enums/OnChangeCallbackReason")
local PluginContext = require("../../Providers/Plugin/PluginContext")
local StateLayerAffordance = require("../../Enums/StateLayerAffordance")
local Text = require("../Text")
local Tokens = require("../../Providers/Style/Tokens")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local calculateInputSliderValue = require("./calculateInputSliderValue")
local create = require("../../Utility/create")
local devAssert = require("../../Utility/devAssert")
local formatInputSliderValue = require("./formatInputSliderValue")
local getDisabledStyle = require("../../Utility/getDisabledStyle")
local getStateLayerStyle = require("../Interactable/getStateLayerStyle")
local named = require("../../Utility/named")
local snapInputSliderValue = require("./snapInputSliderValue")
local tags = require("../../Utility/tags")
local useInputSliderFill = require("./useInputSliderFill")
local useLastInputMode = require("../../Utility/Input/useLastInputMode")
local useSliderDirectionalInput = require("../InternalSlider/useSliderDirectionalInput")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ControlState = ControlState.ControlState
type OnChangeCallbackReason = OnChangeCallbackReason.OnChangeCallbackReason
type Tokens = Tokens.Tokens
type ColorStyleValue = Types.ColorStyleValue
type Value<T> = Types.Value<T>

--* Pixels of pointer travel before a press becomes a scrub instead of a click.
local SCRUB_THRESHOLD = 3
--* A fill that tracks the value makes NumberInput's one increment per pixel read far too fast, so the default
--* sensitivity is one increment every 4 pixels.
local INCREMENTS_PER_PIXEL = 0.25
local DEFAULT_SENSITIVITY = 1
local DEFAULT_GAMEPAD_STEP = 1

--* System cursors are only reachable through the plugin mouse.
local STUDIO_RESIZE_CURSOR = Content.fromUri("rbxasset://SystemCursors/SizeEW")

local VALUE_TAGS = "text-body-small text-align-x-left text-align-y-center gui-object-defaults"

export type InputSliderProps = {
	-- Text shown above the field. Dragging the label scrubs the value, the same as dragging the field. Omit for no label.
	label: Value<string?>?,
	-- Current value. Displayed and filled clamped to `range`.
	value: Value<number>,
	-- Called with each new value. `reason` is `Drag` while scrubbing, `Keyboard` for gamepad steps and typed values committed with Enter, and `FocusLost` for typed values committed on blur. Cancelling a gamepad adjustment calls it with the starting value. Cancelling a typed edit, with Escape or by disabling the field, does not call it.
	onValueChanged: (newValue: number, reason: OnChangeCallbackReason) -> (),
	-- Minimum and maximum value. Scrubbing, stepping, and typed values are clamped to it, and the fill spans it.
	range: Value<NumberRange>,
	-- Spacing of the grid `range.Min + n * step` that scrubbed, stepped, and typed values snap to, with `range.Max` also reachable. Each scrub increment and gamepad step moves one grid step. Omit to scrub and step by 1 without snapping. Must be positive; zero or less fails an assert in development and behaves as if omitted.
	step: Value<number?>?,
	-- Scrub speed multiplier, independent of `step`. Defaults to 1, one increment every 4 pixels. Values above 1 scrub faster and values below 1 give finer control, so 2 doubles the speed and 0.5 halves it. Must be positive; zero or less fails an assert in development and falls back to 1.
	sensitivity: Value<number?>?,
	-- Unit displayed after the value, such as `px`.
	suffix: Value<string?>?,
	-- Called when pointer travel first starts a scrub. A press released without travel enters typing instead.
	onDragStarted: (() -> ())?,
	-- Called when a scrub ends on release.
	onDragEnded: (() -> ())?,
	-- Whether the field ignores input and renders at reduced opacity.
	isDisabled: Value<boolean?>?,
	-- Width of the component. Defaults to filling the parent.
	width: Value<UDim?>?,
} & Types.CommonProps

local defaultProps = {
	sensitivity = DEFAULT_SENSITIVITY,
	isDisabled = false,
	testId = "--foundation-input-slider",
}

type ScrubState = {
	pressX: number,
	originX: number,
	startValue: number,
	hasStarted: boolean,
}

local function isSelectedState(state: ControlState): boolean
	return state == ControlState.Selected or state == ControlState.SelectedPressed
end

local function isHoveredState(state: ControlState): boolean
	return state == ControlState.Hover or state == ControlState.Pressed
end

local function isPointerOver(fieldState: ControlState, labelState: ControlState): boolean
	return isHoveredState(fieldState) or isHoveredState(labelState)
end

--* The fill gradient replaces the field's background, so hover and press need their own layer above it. A scrub
--* keeps the press layer until release, even after the pointer leaves the field.
local function getFieldStateLayerStyle(tokens: Tokens, fieldState: ControlState, isScrubbing: boolean): ColorStyleValue?
	if isScrubbing then
		return getStateLayerStyle(tokens, nil, ControlState.Pressed) :: ColorStyleValue
	elseif isHoveredState(fieldState) then
		return getStateLayerStyle(tokens, nil, fieldState) :: ColorStyleValue
	end
	return nil
end

local function resolveSensitivity(sensitivity: number): number
	local isValid = sensitivity > 0
	devAssert(isValid, `InputSlider: sensitivity must be positive, got {sensitivity}.`)
	return if isValid then sensitivity else DEFAULT_SENSITIVITY
end

local function resolveStep(step: number?): number?
	if step == nil then
		return nil
	end
	local isValid = step > 0
	devAssert(isValid, `InputSlider: step must be positive, got {step}.`)
	return if isValid then step else nil
end

--* Handlers can fire inside a binding (immediate signals, or an instance destroyed by `show`); they must not
--* subscribe it.
local function untracked(handler: (...any) -> ()): (...any) -> ()
	return function(...)
		local args = table.pack(...)
		Vide.untrack(function()
			handler(table.unpack(args, 1, args.n))
		end)
	end
end

--- A compact numeric field for dense property panels. Dragging the field or its label scrubs the value, clicking it
--- types a number, and the field fills in proportion to the value's place in `range`. Controlled: it shows `value`
--- and reports changes through `onValueChanged`, clamped to `range`.
local function InputSlider(inputSliderProps: InputSliderProps): GuiObject
	local props = withDefaults(inputSliderProps, defaultProps)
	local tokens = useTokens()
	local plugin: Plugin? = PluginContext()
	local lastInputMode = useLastInputMode()
	local testId: string = props.testId

	local function range(): NumberRange
		return Value.read(props.range)
	end
	local step = Vide.derive(function(): number?
		return resolveStep(Value.read(props.step))
	end)
	local sensitivity = Vide.derive(function(): number
		return resolveSensitivity(Value.read(props.sensitivity) :: number)
	end)
	local function isDisabled(): boolean
		return Value.read(props.isDisabled) == true
	end

	local isFocused = Vide.source(false)
	local isScrubbing = Vide.source(false)
	local isPressHeld = Vide.source(false)
	local isCaptured = Vide.source(false)
	local fieldState = Vide.source(ControlState.Initialize :: ControlState)
	local labelState = Vide.source(ControlState.Initialize :: ControlState)
	local typedText = Vide.source("")

	local textBox: TextBox? = nil
	local scrub: ScrubState? = nil
	local isTypingCancelled = false
	local captureStartValue = 0
	local shouldAnimateFillRef = { current = false }

	local function isSelected(): boolean
		return isSelectedState(fieldState())
	end
	local function isActive(): boolean
		return isFocused() or isScrubbing() or isCaptured()
	end

	local function getValue(): number
		return Vide.untrack(function(): number
			local current = range()
			return math.clamp(Value.read(props.value), current.Min, current.Max)
		end)
	end

	local function changeValue(newValue: number, reason: OnChangeCallbackReason)
		if newValue ~= getValue() then
			props.onValueChanged(newValue, reason)
		end
	end

	local function focusTextBox()
		local current = textBox
		if current == nil or Vide.untrack(isDisabled) then
			return
		end

		current:CaptureFocus()
		--! Selecting in the same frame as CaptureFocus leaves the last character unselected.
		task.defer(function()
			if current.Parent ~= nil and current:IsFocused() then
				current.SelectionStart = 1
				current.CursorPosition = (utf8.len(current.Text) :: number) + 1
			end
		end)
	end

	local function onDragStart(position: Vector2)
		if Vide.untrack(isDisabled) then
			return
		end
		scrub = {
			pressX = position.X,
			originX = position.X,
			startValue = getValue(),
			hasStarted = false,
		}
		isPressHeld(true)
	end

	local function onDragContinue(position: Vector2)
		local current = scrub
		if current == nil then
			return
		end

		if not current.hasStarted then
			if math.abs(position.X - current.pressX) < SCRUB_THRESHOLD then
				return
			end
			current.hasStarted = true
			current.originX = position.X
			--* A typed commit the caller did not apply leaves the ease pending; a scrub's fill follows the value.
			shouldAnimateFillRef.current = false
			isScrubbing(true)
			if props.onDragStarted then
				props.onDragStarted()
			end
		end

		changeValue(
			calculateInputSliderValue(
				current.startValue,
				position.X - current.originX,
				Vide.untrack(sensitivity) * INCREMENTS_PER_PIXEL,
				Vide.untrack(step),
				Vide.untrack(range)
			),
			OnChangeCallbackReason.Drag
		)
	end

	local function onDragEnd()
		local current = scrub
		scrub = nil
		isPressHeld(false)
		if current == nil then
			return
		end

		if current.hasStarted then
			isScrubbing(false)
			if props.onDragEnded then
				props.onDragEnded()
			end
		else
			focusTextBox()
		end
	end

	--- Ends a scrub without the detector's DragEnd, keeping the scrubbed value.
	local function endScrub()
		local current = scrub
		scrub = nil
		if current == nil or not current.hasStarted then
			return
		end

		isScrubbing(false)
		if props.onDragEnded then
			props.onDragEnded()
		end
	end

	Vide.cleanup(function()
		local current = scrub
		--* The detector can still report DragEnd while it is destroyed; clearing the scrub keeps this to one call.
		scrub = nil
		if current ~= nil and current.hasStarted and props.onDragEnded then
			props.onDragEnded()
		end
	end)

	local function onTextBoxFocused()
		local current = textBox
		if current == nil then
			return
		end
		local text = formatInputSliderValue(getValue())
		isTypingCancelled = false
		typedText(text)
		current.Text = text
		isFocused(true)
	end

	local function onTextBoxFocusLost(enterPressed: boolean, inputThatCausedFocusLoss: InputObject?)
		--* Read before `isFocused` changes: the Text binding then puts the formatted value back at once.
		local text = if textBox then textBox.Text else ""
		isFocused(false)

		--! The engine releases focus on Escape before UserInputService reports the key.
		local isEscape = inputThatCausedFocusLoss ~= nil and inputThatCausedFocusLoss.KeyCode == Enum.KeyCode.Escape
		--* A cancelled edit reports nothing, so a value changed elsewhere during the edit survives.
		if isTypingCancelled or isEscape then
			isTypingCancelled = false
			return
		end

		--* The box shows a rounded value, so committing unedited text would silently round the caller's value.
		local typedValue = tonumber(text)
		local isNaN = typedValue ~= typedValue
		if typedValue == nil or isNaN or text == formatInputSliderValue(getValue()) then
			return
		end

		local newValue = snapInputSliderValue(typedValue, Vide.untrack(step), Vide.untrack(range))
		--* The fill clears this flag only when the value changes, so a no-op commit must not set it.
		if newValue ~= getValue() then
			shouldAnimateFillRef.current = true
		end
		changeValue(
			newValue,
			if enterPressed then OnChangeCallbackReason.Keyboard else OnChangeCallbackReason.FocusLost
		)
	end

	local function onTextBoxTextChanged(current: TextBox)
		--! Unfocused, this is the box echoing the Text binding, from inside it. typedText is only read while focused,
		--! and focusing sets it.
		if not Vide.untrack(isFocused) then
			return
		end
		typedText(current.Text)
	end

	local function cancelTyping()
		local current = textBox
		if current and current:IsFocused() then
			isTypingCancelled = true
			current:ReleaseFocus()
		end
	end

	--* Capture belongs to directional input on the selected field. It keeps the adjusted value and ends once
	--* selection leaves the field, typing starts, or input switches to a pointer or touch, so arrow keys meant for a
	--* text box never step this field.
	local function shouldEndCapture(): boolean
		local mode = lastInputMode()
		local isPointerInput = mode ~= nil and mode ~= InputMode.Directional
		return not isSelected() or isFocused() or isPointerInput
	end

	local function startCapture()
		captureStartValue = getValue()
		isCaptured(not Vide.untrack(shouldEndCapture))
	end

	local function commitCapture()
		isCaptured(false)
	end

	local function cancelCapture()
		changeValue(captureStartValue, OnChangeCallbackReason.Keyboard)
		isCaptured(false)
	end

	useSliderDirectionalInput(
		function()
			return isCaptured() and not isDisabled()
		end,
		function(): number?
			return step() or DEFAULT_GAMEPAD_STEP
		end,
		range,
		false,
		{
			getValue = getValue,
			onStep = function(newValue: number)
				if Vide.untrack(step) == nil then
					--* The hook snaps to a grid from `range.Min`; only its direction is kept, to match an unsnapped scrub.
					local currentValue = getValue()
					local direction = math.sign(newValue - currentValue)
					local currentRange = Vide.untrack(range)
					newValue =
						math.clamp(currentValue + direction * DEFAULT_GAMEPAD_STEP, currentRange.Min, currentRange.Max)
				end
				changeValue(newValue, OnChangeCallbackReason.Keyboard)
			end,
			onExit = cancelCapture,
		}
	)

	--* Not reading isCaptured: an effect may not write a source it reads. Starting a capture checks the same rule.
	Vide.effect(function()
		if shouldEndCapture() then
			Vide.untrack(commitCapture)
		end
	end)

	--* Keyboard users type first and gamepad users adjust first: Enter on a selected field starts typing, while A
	--* captures it for directional adjustment. Either key commits a capture.
	local function onFieldActivated(_instance: GuiObject, input: InputObject)
		local isEnter = input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter
		if not isEnter and input.KeyCode ~= Enum.KeyCode.ButtonA then
			return
		end

		if Vide.untrack(isCaptured) then
			commitCapture()
		elseif isEnter then
			focusTextBox()
		else
			startCapture()
		end
	end

	Vide.effect(function()
		if isDisabled() then
			Vide.untrack(function()
				isCaptured(false)
				cancelTyping()
				endScrub()
			end)
		end
	end)

	local showsResizeCursor = Vide.derive(function(): boolean
		return not isDisabled() and not isFocused() and (isScrubbing() or isPointerOver(fieldState(), labelState()))
	end)

	if plugin then
		local mouse = plugin:GetMouse()
		Vide.effect(function()
			if not showsResizeCursor() then
				return
			end
			Vide.untrack(function()
				local previousIcon = mouse.IconContent
				mouse.IconContent = STUDIO_RESIZE_CURSOR
				Vide.cleanup(function()
					mouse.IconContent = previousIcon
				end)
			end)
		end)
	end

	local fill = useInputSliderFill(props.value, props.range, isDisabled, shouldAnimateFillRef)

	local function displayText(): string
		if isFocused() then
			return typedText()
		end
		local current = range()
		return formatInputSliderValue(math.clamp(Value.read(props.value), current.Min, current.Max))
	end

	local function valueStyle(): ColorStyleValue
		local content = tokens().Color.Content
		local color = if isActive() then content.Emphasis else content.Default
		return getDisabledStyle(color :: ColorStyleValue, isDisabled())
	end
	local function suffixStyle(): ColorStyleValue
		local content = tokens().Color.Content
		local color = if isActive() then content.Default else content.Muted
		return getDisabledStyle(color :: ColorStyleValue, isDisabled())
	end

	local stateLayerStyle = Vide.derive(function(): ColorStyleValue?
		if isDisabled() or isFocused() or isCaptured() then
			return nil
		end
		return getFieldStateLayerStyle(tokens(), fieldState(), isScrubbing())
	end)

	--* The engine makes any parent of a UIDragDetector a selection target, and A or Enter on a selected field would
	--* start a selection-mode drag that ends by entering typing. An active scrub keeps its detector, so a stray key
	--* press cannot strand it without a DragEnd.
	local function isDetectorPresent(): boolean
		return isScrubbing() or isPressHeld() or lastInputMode() ~= InputMode.Directional
	end
	--! A detector disabled under a held press never reports DragEnd, and the engine then swallows every later click,
	--! so disabling waits for the press to be released.
	local function isDetectorEnabled(): boolean
		return not isFocused() and (not isDisabled() or isPressHeld())
	end

	local function scrubDragDetector(testIdSuffix: string)
		return Vide.show(isDetectorPresent, function()
			return create("UIDragDetector")({
				Name = "DragDetector",
				DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
				SelectionModeDragSpeed = UDim2.new(),
				Enabled = isDetectorEnabled,
				tags(`data-testid={testId}--{testIdSuffix}`),
				DragStart = untracked(onDragStart),
				DragContinue = untracked(onDragContinue),
				DragEnd = untracked(onDragEnd),
			})
		end)
	end

	local function hasLabel(): boolean
		local label = Value.read(props.label)
		return label ~= nil and label ~= ""
	end

	local function labelView(): GuiObject
		return named(
			"Label",
			View({
				tag = "auto-xy",
				onStateChanged = function(state: ControlState)
					labelState(state)
				end,
				stateLayer = { affordance = StateLayerAffordance.None },
				selection = { Selectable = false },
				isDisabled = isDisabled,
				LayoutOrder = 1,
				testId = `{testId}--label`,
				children = {
					named(
						"Text",
						InputLabel({
							Text = function(): string
								return Value.read(props.label) or ""
							end,
							size = InputLabelSize.XSmall,
							isDisabled = isDisabled,
							testId = `{testId}--label-text`,
						})
					),
					scrubDragDetector("label--drag-detector"),
				},
			})
		)
	end

	local function hasSuffix(): boolean
		return Value.read(props.suffix) ~= nil
	end

	local function suffixText(): GuiObject
		return named(
			"Suffix",
			Text({
				Text = function(): string
					return Value.read(props.suffix) or ""
				end,
				tag = "auto-xy text-body-small",
				textStyle = suffixStyle,
				LayoutOrder = 2,
				testId = `{testId}--suffix`,
			})
		)
	end

	local function optional(isReactive: boolean, isPresent: () -> boolean, render: () -> GuiObject): any
		if isReactive then
			return Vide.show(isPresent, render :: any)
		end
		return if isPresent() then render() else nil
	end

	local valueBox = create("TextBox")({
		Name = "Value",
		Text = displayText,
		ClearTextOnFocus = false,
		TextEditable = function()
			return not isDisabled()
		end,
		Interactable = function()
			return isFocused()
		end,
		Selectable = false,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		TextColor3 = function()
			return valueStyle().Color3 :: Color3
		end,
		TextTransparency = function()
			return valueStyle().Transparency :: number
		end,
		LayoutOrder = 1,
		tags(VALUE_TAGS, `data-testid={testId}--textbox`),
		Focused = untracked(onTextBoxFocused),
		FocusLost = untracked(onTextBoxFocusLost),
		Vide.action(function(instance: Instance)
			local current = instance :: TextBox
			textBox = current
			Vide.cleanup(current:GetPropertyChangedSignal("Text"):Connect(untracked(function()
				onTextBoxTextChanged(current)
			end)))
			Vide.cleanup(function()
				if textBox == current then
					textBox = nil
				end
			end)
		end),
	})

	local field = View({
		tag = function()
			return {
				["size-full-600 radius-small"] = true,
				["stroke-standard stroke-position-inner stroke-system-emphasis"] = isActive(),
			}
		end,
		stateLayer = { affordance = StateLayerAffordance.None },
		backgroundStyle = {
			Color3 = Color3.new(1, 1, 1),
			--! Foundation: a transparency of 0 lets the style rules override this background.
			Transparency = 0.001,
		},
		cursor = function(): Types.Cursor
			local current = tokens()
			return {
				radius = UDim.new(0, current.Radius.Small),
				offset = current.Stroke.Thick,
				borderWidth = current.Stroke.Thick,
			}
		end,
		onStateChanged = function(state: ControlState)
			fieldState(state)
		end,
		onActivated = onFieldActivated,
		isDisabled = isDisabled,
		LayoutOrder = 2,
		testId = `{testId}--field`,
		children = {
			create("UIGradient")({
				Name = "Fill",
				Color = fill.color,
				Transparency = fill.transparency,
				Offset = fill.offset,
				tags(`data-testid={testId}--fill`),
			}),
			scrubDragDetector("field--drag-detector"),
			Vide.show(function()
				return stateLayerStyle() ~= nil
			end, function()
				return named(
					"StateLayer",
					View({
						tag = "size-full radius-small",
						backgroundStyle = function(): ColorStyleValue
							return stateLayerStyle() or {}
						end,
						ZIndex = 2,
						testId = `{testId}--state-layer`,
					})
				)
			end),
			named(
				"Content",
				View({
					tag = "row align-y-center gap-xxsmall size-full padding-x-small",
					ZIndex = 3,
					children = {
						valueBox,
						optional(type(props.suffix) == "function", hasSuffix, suffixText),
					},
				})
			),
		},
	})
	field.Name = "Field"

	local root = View(withCommonProps(props, {
		Size = function()
			return UDim2.new(Value.read(props.width) or UDim.new(1, 0), UDim.new())
		end,
		tag = "col gap-small auto-y",
		--* React sets the group only while captured; the Stop behaviors follow in the effect below.
		selectionGroup = function()
			return isCaptured()
		end,
		children = {
			optional(type(props.label) == "function", hasLabel, labelView),
			field,
		},
	}) :: any)

	Vide.effect(function()
		local behavior = if isCaptured() then Enum.SelectionBehavior.Stop else Enum.SelectionBehavior.Escape
		root.SelectionBehaviorUp = behavior
		root.SelectionBehaviorDown = behavior
		root.SelectionBehaviorLeft = behavior
		root.SelectionBehaviorRight = behavior
	end)

	return root
end

return InputSlider

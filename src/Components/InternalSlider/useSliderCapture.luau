local Vide = require("../../Packages/Vide")

local Services = require("../../Utility/Wrappers/Services")

local ControlState = require("../../Enums/ControlState")
type ControlState = ControlState.ControlState
local InputMode = require("../../Utility/Input/InputMode")
type InputMode = InputMode.InputMode

local getSelectionEntryDirection = require("../Slider/getSelectionEntryDirection")
local useSliderCaptureKeys = require("../Slider/useSliderCaptureKeys")

local useSliderDirectionalInput = require("./useSliderDirectionalInput")
local useSliderThumbs = require("./useSliderThumbs")
type InternalSliderThumbConfig = useSliderThumbs.InternalSliderThumbConfig

local GuiService = Services.GuiService
local RunService = Services.RunService

export type Ref = { current: GuiObject? }

export type SliderCaptureProps = {
	thumbs: { InternalSliderThumbConfig },
	rootRef: Ref,
	range: () -> NumberRange,
	step: () -> number?,
	isVertical: () -> boolean,
	isDisabled: () -> boolean,
	lastInputMode: () -> InputMode?,
	updateThumbValue: (index: number, newValue: number) -> (),
	clampToNeighbors: (index: number, value: number) -> number,
	onCaptureStarted: (() -> ())?,
	onCaptureEnded: (() -> ())?,
}

export type SliderCapture = {
	controlState: () -> ControlState,
	isCaptured: () -> boolean,
	isSelected: () -> boolean,
	activeThumbIndex: () -> number,
	setActiveIndex: (index: number) -> (),
	onStateChanged: (state: ControlState) -> (),
	focusTargetRef: Ref,
	captureTargetRef: Ref,
}

local MAX_SELECTION_ATTEMPTS = 10

--- Selection and capture of an InternalSlider: Enter or A captures it for directional input, which then steps the
--- active thumb. Call it while the component is being created.
local function useSliderCapture(props: SliderCaptureProps): SliderCapture
	local thumbCount = #props.thumbs

	local controlState = Vide.source(ControlState.Initialize :: ControlState)
	local isCaptured = Vide.source(false)
	local activeIndex = Vide.source(1)

	local focusTargetRef: Ref = { current = nil }
	local captureTargetRef: Ref = { current = nil }

	local function activeThumbIndex(): number
		return math.min(activeIndex(), thumbCount)
	end

	local function isSelected(): boolean
		local state = controlState()
		return isCaptured() or state == ControlState.Selected or state == ControlState.SelectedPressed
	end

	useSliderCaptureKeys(function()
		return isSelected() and not props.isDisabled()
	end, function()
		if not Vide.untrack(isCaptured) then
			isCaptured(true)
		elseif thumbCount > 1 then
			activeIndex(Vide.untrack(activeThumbIndex) % thumbCount + 1)
		end
	end)

	local function exitCapture()
		isCaptured(false)
		GuiService.SelectedObject = focusTargetRef.current
	end

	Vide.effect(function()
		if props.isDisabled() then
			isCaptured(false)
		end
	end)

	--* Capture belongs to directional input, so switching to a pointer or touch ends it before that input can start a
	--* drag of its own.
	local previousInputMode = Vide.untrack(props.lastInputMode)
	Vide.effect(function()
		local inputMode = props.lastInputMode()
		local didInputModeChange = inputMode ~= previousInputMode
		previousInputMode = inputMode
		if
			didInputModeChange
			and inputMode ~= nil
			and inputMode ~= InputMode.Directional
			and Vide.untrack(isCaptured)
		then
			isCaptured(false)
		end
	end)

	local wasCaptured = false
	Vide.effect(function()
		local captured = isCaptured()
		if captured == wasCaptured then
			return
		end
		wasCaptured = captured
		Vide.untrack(function()
			if captured then
				if props.onCaptureStarted then
					props.onCaptureStarted()
				end
			elseif props.onCaptureEnded then
				props.onCaptureEnded()
			end
		end)
	end)

	Vide.cleanup(function()
		if wasCaptured and props.onCaptureEnded then
			props.onCaptureEnded()
		end
	end)

	--* Dragging can select the slider's root or one of its parts; selection belongs on the focus target.
	Vide.cleanup(GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local selectedObject = GuiService.SelectedObject
		local root = props.rootRef.current
		if root == nil or selectedObject == nil then
			return
		end
		local isUnexpectedSliderSelection = selectedObject == root
			or (
				selectedObject:IsDescendantOf(root)
				and selectedObject ~= focusTargetRef.current
				and selectedObject ~= captureTargetRef.current
			)
		if isUnexpectedSliderSelection then
			GuiService.SelectedObject = focusTargetRef.current
		end
	end))

	Vide.effect(function()
		if not isCaptured() then
			return
		end
		Vide.untrack(function()
			local captureTarget: GuiObject? = nil
			local connection: RBXScriptConnection? = nil
			local retryConnection: RBXScriptConnection? = nil

			--* React selects the capture cursor after commit. Here the cursor is parented only once the current
			--* update finishes, and selecting an unparented object does nothing.
			local thread = task.defer(function()
				captureTarget = captureTargetRef.current
				GuiService.SelectedObject = captureTarget

				--* The engine rejects a selection whose object has not been laid out yet.
				if GuiService.SelectedObject ~= captureTarget then
					local attempts = 0
					retryConnection = RunService.Heartbeat:Connect(function()
						attempts += 1
						GuiService.SelectedObject = captureTarget
						if GuiService.SelectedObject == captureTarget or attempts >= MAX_SELECTION_ATTEMPTS then
							if retryConnection then
								retryConnection:Disconnect()
								retryConnection = nil
							end
						end
					end)
				end

				connection = GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
					if GuiService.SelectedObject ~= captureTargetRef.current and retryConnection == nil then
						isCaptured(false)
					end
				end)
			end)

			Vide.cleanup(function()
				if coroutine.status(thread) == "suspended" then
					task.cancel(thread)
				end
				if connection then
					connection:Disconnect()
				end
				if retryConnection then
					retryConnection:Disconnect()
				end
				--* Not every engine configuration clears a selection whose object unmounts, so a release that leaves
				--* the cursor selected hands selection back to the focus target.
				if captureTarget ~= nil and GuiService.SelectedObject == captureTarget then
					GuiService.SelectedObject = focusTargetRef.current
				end
			end)
		end)
	end)

	useSliderDirectionalInput(
		function()
			return isCaptured() and not props.isDisabled()
		end,
		props.step,
		props.range,
		props.isVertical,
		{
			getValue = function()
				return props.thumbs[activeThumbIndex()].value()
			end,
			onStep = function(newValue: number)
				local index = activeThumbIndex()
				props.updateThumbValue(index, props.clampToNeighbors(index, newValue))
			end,
			onExit = exitCapture,
		}
	)

	local wasSelected = false
	local function onStateChanged(state: ControlState)
		controlState(state)
		local isNowSelected = state == ControlState.Selected or state == ControlState.SelectedPressed
		if thumbCount > 1 and isNowSelected and not wasSelected then
			--* Capturing then steps the thumb nearest the side selection came from.
			activeIndex(if getSelectionEntryDirection(Vide.untrack(props.isVertical)) < 0 then thumbCount else 1)
		end
		wasSelected = isNowSelected
	end

	return {
		controlState = controlState,
		isCaptured = isCaptured,
		isSelected = isSelected,
		activeThumbIndex = activeThumbIndex,
		setActiveIndex = function(index: number)
			activeIndex(index)
		end,
		onStateChanged = onStateChanged,
		focusTargetRef = focusTargetRef,
		captureTargetRef = captureTargetRef,
	}
end

return useSliderCapture

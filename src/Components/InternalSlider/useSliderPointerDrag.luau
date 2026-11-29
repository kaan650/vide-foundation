local Vide = require("../../Packages/Vide")

local InputMode = require("../../Utility/Input/InputMode")
local Services = require("../../Utility/Wrappers/Services")
local getInputMode = require("../../Utility/Input/getInputMode")

local calculateSliderFraction = require("../Slider/calculateSliderFraction")
local getGuiInputPosition = require("../Slider/getGuiInputPosition")

local useSliderThumbs = require("./useSliderThumbs")
type InternalSliderThumbConfig = useSliderThumbs.InternalSliderThumbConfig

local UserInputService = Services.UserInputService

export type SliderPointerDragProps = {
	thumbs: { InternalSliderThumbConfig },
	rootRef: { current: GuiObject? },
	isVertical: () -> boolean,
	getThumbTrackFraction: (index: number) -> number,
	seekThumbToTrackFraction: (index: number, trackFraction: number) -> (),
	setActiveIndex: (index: number) -> (),
	onDragStarted: (() -> ())?,
	onDragEnded: (() -> ())?,
}

export type SliderPointerDrag = {
	draggedIndex: () -> number?,
	onThumbDragStarted: (index: number) -> (),
	onThumbDragEnded: () -> (),
	onTrackDragStarted: (inputPosition: Vector2) -> (),
	onTrackDrag: (inputPosition: Vector2) -> (),
	onTrackDragEnded: () -> (),
}

--* Knob positions come from layout math, so distances this close count as a tie.
local TIE_TOLERANCE = 1e-9

--* A tie goes to the earlier thumb.
local function getNearestThumbIndex(fraction: number, fractions: { number }): number
	local nearestIndex = 1
	local nearestDistance = math.abs(fractions[1] - fraction)
	for index = 2, #fractions do
		local distance = math.abs(fractions[index] - fraction)
		if distance < nearestDistance - TIE_TOLERANCE then
			nearestIndex = index
			nearestDistance = distance
		end
	end
	return nearestIndex
end

--- Pointer drags of an InternalSlider: on a thumb, or on the track, where the nearest thumb jumps to the press.
local function useSliderPointerDrag(props: SliderPointerDragProps): SliderPointerDrag
	local draggedIndex = Vide.source(nil :: number?)
	local trackDragIndex: number? = nil

	local function onThumbDragStarted(index: number)
		draggedIndex(index)
		props.setActiveIndex(index)
		if props.onDragStarted then
			props.onDragStarted()
		end
	end

	local function onThumbDragEnded()
		draggedIndex(nil)
		if props.onDragEnded then
			props.onDragEnded()
		end
	end

	local function getTrackFraction(inputPosition: Vector2): number?
		local track = props.rootRef.current
		if not track then
			return nil
		end
		return calculateSliderFraction(getGuiInputPosition(inputPosition, track), track, props.isVertical())
	end

	local function onTrackDragStarted(inputPosition: Vector2)
		local fraction = getTrackFraction(inputPosition)
		--* The input mode source can lag a press that is itself the first pointer input, so the press reads the
		--* input type it was made with.
		local isDirectional = getInputMode(UserInputService:GetLastInputType()) == InputMode.Directional
		if isDirectional or fraction == nil then
			return
		end

		local fractions = {}
		for index in props.thumbs do
			fractions[index] = props.getThumbTrackFraction(index)
		end
		local index = getNearestThumbIndex(fraction, fractions)
		trackDragIndex = index
		onThumbDragStarted(index)
		props.seekThumbToTrackFraction(index, fraction)
	end

	local function onTrackDrag(inputPosition: Vector2)
		local index = trackDragIndex
		local fraction = getTrackFraction(inputPosition)
		if index == nil or fraction == nil then
			return
		end
		props.seekThumbToTrackFraction(index, fraction)
	end

	local function onTrackDragEnded()
		if trackDragIndex == nil then
			return
		end
		trackDragIndex = nil
		onThumbDragEnded()
	end

	local getDraggedIndex: () -> number? = draggedIndex :: any
	return {
		draggedIndex = getDraggedIndex,
		onThumbDragStarted = onThumbDragStarted,
		onThumbDragEnded = onThumbDragEnded,
		onTrackDragStarted = onTrackDragStarted,
		onTrackDrag = onTrackDrag,
		onTrackDragEnded = onTrackDragEnded,
	}
end

return useSliderPointerDrag

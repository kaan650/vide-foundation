local Vide = require("../../Packages/Vide")

local Types = require("../Types")
local View = require("../View")
local calculateSliderFraction = require("./calculateSliderFraction")
local create = require("../../Utility/create")
local getGuiInputPosition = require("./getGuiInputPosition")
local withCommonProps = require("../../Utility/withCommonProps")

export type SliderThumbProps = {
	track: () -> GuiObject?,
	fraction: () -> number,
	isVertical: () -> boolean,
	isDisabled: () -> boolean,
	isDragEnabled: () -> boolean,
	-- The thumb's visual, named by the caller after its React key.
	knob: Types.Children?,
	onSeek: (fraction: number) -> (),
	getBounds: () -> (number, number),
	testId: string,
	onDragStarted: (() -> ())?,
	onDragEnded: (() -> ())?,
} & Types.CommonProps

--- One draggable thumb of a slider: its knob over a drag target that seeks within `getBounds()`. The caller places
--- it with `AnchorPoint` and `Position`.
local function SliderThumb(props: SliderThumbProps): GuiObject
	local lastAcceptedFraction = Vide.untrack(props.fraction)

	local function onDragStart()
		lastAcceptedFraction = props.fraction()
		if props.onDragStarted then
			props.onDragStarted()
		end
	end

	local function onDrag(position: Vector2)
		local track = props.track()
		if not track then
			return
		end
		local fraction = calculateSliderFraction(getGuiInputPosition(position, track), track, props.isVertical())
		local minBound, maxBound = props.getBounds()
		local acceptedFraction = math.clamp(fraction, minBound, maxBound)
		if acceptedFraction ~= lastAcceptedFraction then
			lastAcceptedFraction = acceptedFraction
			props.onSeek(acceptedFraction)
		end
	end

	local function onDragEnd()
		if props.onDragEnded then
			props.onDragEnded()
		end
	end

	local dragTarget = View({
		tag = "size-full",
		ZIndex = 2,
		testId = `{props.testId}--drag-target`,
		children = Vide.show(props.isDragEnabled, function()
			return create("UIDragDetector")({
				Name = "DragDetector",
				DragStyle = Enum.UIDragDetectorDragStyle.Scriptable,
				DragStart = onDragStart,
				DragContinue = onDrag,
				DragEnd = onDragEnd,
				Enabled = function()
					return not props.isDisabled()
				end,
			})
		end),
	})
	dragTarget.Name = "DragTarget"

	local knob: GuiObject? = nil
	if props.knob ~= nil then
		knob = View({
			tag = "size-0-0 auto-xy",
			testId = `{props.testId}--custom-knob`,
			children = props.knob,
		})
		knob.Name = "Knob"
	end

	local viewProps = withCommonProps(props, {
		tag = "size-0-0 auto-xy",
		children = { dragTarget, knob },
	}) :: any
	viewProps.ZIndex = props.ZIndex or 2
	return View(viewProps)
end

return SliderThumb

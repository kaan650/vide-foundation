local foundation = require("../foundation")
local VF = foundation.VF
local VideFoundation = require("@game/ReplicatedStorage/Packages/VideFoundation")
local Vide = foundation.Vide

local OnChangeCallbackReason = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/OnChangeCallbackReason")

type InputSliderProps = VideFoundation.InputSliderProps
type OnChangeCallbackReason = OnChangeCallbackReason.OnChangeCallbackReason

local FIELD_WIDTH = UDim.new(0, 200)

local function Group(props: { caption: string, LayoutOrder: number?, children: any })
	return VF.View({
		tag = "col align-x-left gap-small auto-xy",
		LayoutOrder = props.LayoutOrder,
		children = {
			VF.Text({
				Text = props.caption,
				tag = "auto-xy text-caption-small text-align-x-left content-default",
				LayoutOrder = 1,
			}),
			VF.View({
				tag = "auto-xy",
				LayoutOrder = 2,
				children = props.children,
			}),
		},
	})
end

local function Row(children: { any })
	return VF.View({ tag = "row wrap gap-xxlarge size-full-0 auto-y", children = children })
end

type StatefulProps = {
	defaultValue: number,
	label: string?,
	suffix: string?,
	range: NumberRange,
	step: number?,
	sensitivity: number?,
	isDisabled: boolean?,
	width: UDim?,
	onChanged: ((value: number, reason: OnChangeCallbackReason) -> ())?,
	onDragStarted: (() -> ())?,
	onDragEnded: (() -> ())?,
}

--- An InputSlider that keeps its own value, starting at `defaultValue`.
local function StatefulInputSlider(props: StatefulProps)
	local value = Vide.source(props.defaultValue)

	return VF.InputSlider({
		label = props.label,
		suffix = props.suffix,
		value = value,
		onValueChanged = function(newValue: number, reason: OnChangeCallbackReason)
			value(newValue)
			if props.onChanged then
				props.onChanged(newValue, reason)
			end
		end,
		range = props.range,
		step = props.step,
		sensitivity = props.sensitivity,
		isDisabled = props.isDisabled,
		width = props.width or FIELD_WIDTH,
		onDragStarted = props.onDragStarted,
		onDragEnded = props.onDragEnded,
	})
end

local function PlaygroundStory(controls: { [string]: any })
	local value = Vide.source(12)
	local lastReason = Vide.source(nil :: OnChangeCallbackReason?)
	local getLastReason: () -> OnChangeCallbackReason? = lastReason :: any

	return VF.View({
		tag = "col gap-medium size-full-0 auto-y",
		children = {
			VF.InputSlider({
				label = controls.label,
				suffix = function(): string?
					local suffix = controls.suffix()
					return if suffix == "" then nil else suffix
				end,
				value = value,
				onValueChanged = function(newValue: number, reason: OnChangeCallbackReason)
					value(newValue)
					lastReason(reason)
				end,
				range = function()
					local minimum, maximum = controls.minimum(), controls.maximum()
					return NumberRange.new(math.min(minimum, maximum), math.max(minimum, maximum))
				end,
				step = function(): number?
					local step = controls.step()
					return if step == 0 then nil else step
				end,
				sensitivity = controls.sensitivity,
				isDisabled = controls.isDisabled,
				width = function(): UDim?
					local width = controls.width()
					return if width == 0 then nil else UDim.new(0, width)
				end,
				LayoutOrder = 1,
			}),
			VF.Text({
				Text = function()
					return `Value: {value()} — last change: {getLastReason() or "none"}`
				end,
				tag = "auto-xy text-body-medium text-align-x-left content-emphasis",
				LayoutOrder = 2,
			}),
		},
	})
end

local function UsageStory()
	return Group({
		caption = "Corner radius",
		children = StatefulInputSlider({
			defaultValue = 12,
			label = "Corner radius",
			suffix = "px",
			range = NumberRange.new(0, 100),
		}),
	})
end

local function ScrubbingStory()
	local isScrubbing = Vide.source(false)
	local scrubCount = Vide.source(0)

	return VF.View({
		tag = "col gap-large size-full-0 auto-y",
		children = {
			Row({
				Group({
					caption = "step 5, sensitivity 2",
					LayoutOrder = 1,
					children = StatefulInputSlider({
						defaultValue = 90,
						label = "Rotation",
						suffix = "°",
						range = NumberRange.new(0, 360),
						step = 5,
						sensitivity = 2,
						onDragStarted = function()
							isScrubbing(true)
						end,
						onDragEnded = function()
							isScrubbing(false)
							scrubCount(Vide.untrack(scrubCount) + 1)
						end,
					}),
				}),
				Group({
					caption = "No step, sensitivity 0.5",
					LayoutOrder = 2,
					children = StatefulInputSlider({
						defaultValue = 50,
						label = "Opacity",
						suffix = "%",
						range = NumberRange.new(0, 100),
						sensitivity = 0.5,
					}),
				}),
			}),
			VF.Text({
				Text = function()
					return `Scrubbing: {isScrubbing()} — scrubs ended: {scrubCount()}`
				end,
				tag = "auto-xy text-body-medium text-align-x-left content-emphasis",
				LayoutOrder = 2,
			}),
		},
	})
end

local FILL_VALUES = { 0, 25, 50, 75, 100, 150 }

local function FillStory()
	local groups = {}
	for index, value in FILL_VALUES do
		groups[index] = Group({
			caption = if value > 100 then `{value} (clamped)` else tostring(value),
			LayoutOrder = index,
			children = StatefulInputSlider({
				defaultValue = value,
				label = "Value",
				range = NumberRange.new(0, 100),
			}),
		})
	end
	return Row(groups)
end

local STEP_EXAMPLES: { { caption: string, step: number?, range: NumberRange, defaultValue: number } } = {
	{ caption = "No step", range = NumberRange.new(0, 100), defaultValue = 12.3 },
	{ caption = "Step 1", step = 1, range = NumberRange.new(0, 100), defaultValue = 12 },
	{ caption = "Step 5", step = 5, range = NumberRange.new(0, 100), defaultValue = 12 },
	{ caption = "Step 0.25", step = 0.25, range = NumberRange.new(0, 10), defaultValue = 1 },
	{ caption = "Step 10, max 47", step = 10, range = NumberRange.new(0, 47), defaultValue = 40 },
	{ caption = "Step 5 from 3", step = 5, range = NumberRange.new(3, 50), defaultValue = 8 },
}

local function StepSnappingStory()
	local groups = {}
	for index, example in STEP_EXAMPLES do
		groups[index] = Group({
			caption = example.caption,
			LayoutOrder = index,
			children = StatefulInputSlider({
				defaultValue = example.defaultValue,
				label = "Value",
				range = example.range,
				step = example.step,
			}),
		})
	end
	return Row(groups)
end

local FORMAT_EXAMPLES: { { caption: string, value: number, suffix: string? } } = {
	{ caption = "Whole", value = 360, suffix = "°" },
	{ caption = "Three decimals", value = 1 / 3 },
	{ caption = "Rounded up", value = 12.3456, suffix = "px" },
	{ caption = "Tiny negative", value = -0.0001 },
	{ caption = "Negative", value = -2.5, suffix = "m" },
}

local function FormattingStory()
	local groups = {}
	for index, example in FORMAT_EXAMPLES do
		groups[index] = Group({
			caption = example.caption,
			LayoutOrder = index,
			children = StatefulInputSlider({
				defaultValue = example.value,
				label = "Value",
				suffix = example.suffix,
				range = NumberRange.new(-10, 400),
			}),
		})
	end
	return Row(groups)
end

local WIDTH_EXAMPLES: { { caption: string, width: UDim } } = {
	{ caption = "120", width = UDim.new(0, 120) },
	{ caption = "200", width = UDim.new(0, 200) },
	{ caption = "320", width = UDim.new(0, 320) },
}

local function WidthsStory()
	local groups = {}
	for index, example in WIDTH_EXAMPLES do
		groups[index] = Group({
			caption = example.caption,
			LayoutOrder = index,
			children = StatefulInputSlider({
				defaultValue = 40,
				label = "Value",
				suffix = "px",
				range = NumberRange.new(0, 100),
				width = example.width,
			}),
		})
	end
	return VF.View({
		tag = "col gap-xxlarge size-full-0 auto-y",
		children = {
			Row(groups),
			VF.View({
				tag = "col gap-small size-full-0 auto-y",
				LayoutOrder = 2,
				children = {
					VF.Text({
						Text = "Default (fills the parent)",
						tag = "auto-xy text-caption-small text-align-x-left content-default",
						LayoutOrder = 1,
					}),
					VF.InputSlider({
						label = "Value",
						suffix = "px",
						value = 40,
						onValueChanged = function() end,
						range = NumberRange.new(0, 100),
						LayoutOrder = 2,
					}),
				},
			}),
		},
	})
end

local function StatesStory()
	local states: { { caption: string, label: string?, suffix: string?, isDisabled: boolean? } } = {
		{ caption = "Enabled", label = "Value", suffix = "px" },
		{ caption = "Disabled", label = "Value", suffix = "px", isDisabled = true },
		{ caption = "No label", suffix = "px" },
		{ caption = "No suffix", label = "Value" },
	}

	local groups = {}
	for index, state in states do
		groups[index] = Group({
			caption = state.caption,
			LayoutOrder = index,
			children = StatefulInputSlider({
				defaultValue = 40,
				label = state.label,
				suffix = state.suffix,
				range = NumberRange.new(0, 100),
				isDisabled = state.isDisabled,
			}),
		})
	end
	return Row(groups)
end

return foundation.sections({
	summary = "A compact numeric field for dense property panels. Drag the field or its label horizontally to scrub the value, or click it to type an exact number. The field fills in proportion to where the value sits within `range`.",
	controls = {
		label = "Corner radius",
		suffix = "px",
		minimum = 0,
		maximum = 100,
		step = 0,
		sensitivity = 1,
		isDisabled = false,
		width = 240,
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{ name = "Usage", story = UsageStory },
		{ name = "Scrubbing", story = ScrubbingStory },
		{ name = "Fill", story = FillStory },
		{ name = "Step snapping", story = StepSnappingStory },
		{ name = "Formatting", story = FormattingStory },
		{ name = "Widths", story = WidthsStory },
		{ name = "States", story = StatesStory },
	},
})

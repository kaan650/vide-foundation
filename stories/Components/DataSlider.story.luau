local foundation = require("../foundation")
local MatrixGrid = require("../Shared/MatrixGrid")
local VF = foundation.VF
local Vide = foundation.Vide
local UILabs = foundation.UILabs

local DataSliderAccessoryPlacement =
	require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/DataSliderAccessoryPlacement")
local InputSize = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/InputSize")
local SliderType = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/SliderType")

type DataSliderAccessoryPlacement = DataSliderAccessoryPlacement.DataSliderAccessoryPlacement
type InputSize = InputSize.InputSize

local IconName = VF.Enums.IconName

local SIZE_ORDER: { InputSize } = {
	InputSize.XSmall,
	InputSize.Small,
	InputSize.Medium,
	InputSize.Large,
}

local PLACEMENT_ORDER: { DataSliderAccessoryPlacement } = {
	DataSliderAccessoryPlacement.Bottom,
	DataSliderAccessoryPlacement.Sides,
	DataSliderAccessoryPlacement.Top,
}

local MUTE = { text = "Mute", icon = IconName.SpeakerNoLines }
local LOUD = { text = "Loud", icon = IconName.Speaker }

local SAMPLE_WIDTH = UDim.new(0, 320)
local NARROW_WIDTHS = { 360, 220, 150 }

--- A controlled DataSlider holding its own value.
local function controlledSlider(props: { [string]: any })
	local value = Vide.source(props.value or 0.5)
	local sliderProps = table.clone(props)
	sliderProps.value = value
	sliderProps.onValueChanged = function(newValue: any)
		value(newValue)
	end
	return VF.DataSlider(sliderProps :: any)
end

local function PlaygroundStory(controls: { [string]: any })
	local function accessory(text: () -> string, hasIcon: () -> boolean, icon: string)
		return function()
			local currentText = text()
			return {
				text = if currentText ~= "" then currentText else nil,
				icon = if hasIcon() then icon else nil,
			}
		end
	end

	return VF.View({
		tag = "size-full-0 auto-y",
		children = controlledSlider({
			label = controls.label,
			leading = accessory(controls.leadingText, controls.leadingIcon, IconName.SpeakerNoLines),
			trailing = accessory(controls.trailingText, controls.trailingIcon, IconName.Speaker),
			accessoryPlacement = controls.accessoryPlacement,
			size = controls.size,
			isDisabled = controls.isDisabled,
			isContained = controls.isContained,
			step = function()
				local step: number = controls.step()
				return if step > 0 then step else nil
			end,
			width = function()
				local width: number = controls.width()
				return if width > 0 then UDim.new(0, width) else UDim.new(1, 0)
			end,
		}),
	})
end

local function UsageStory()
	return VF.View({
		tag = "col gap-xlarge size-full-0 auto-y",
		children = {
			controlledSlider({
				label = "Volume",
				leading = MUTE,
				trailing = LOUD,
				width = SAMPLE_WIDTH,
				LayoutOrder = 1,
			}),
			controlledSlider({
				type = SliderType.Range,
				label = "Price",
				leading = { text = "Low" },
				trailing = { text = "High" },
				value = NumberRange.new(25, 75),
				range = NumberRange.new(0, 100),
				width = SAMPLE_WIDTH,
				LayoutOrder = 2,
			}),
		},
	})
end

local function PlacementsStory()
	local rows: { MatrixGrid.MatrixGridRow } = {}
	for index, placement in PLACEMENT_ORDER do
		rows[index] = {
			label = MatrixGrid.matrixLabel(placement),
			cells = {
				controlledSlider({
					label = "Volume",
					leading = MUTE,
					trailing = LOUD,
					accessoryPlacement = placement,
					width = SAMPLE_WIDTH,
				}),
			},
		}
	end

	return MatrixGrid.MatrixGrid({
		labelColumnWidth = 80,
		showHeader = false,
		columnHeaders = {},
		cellColumnWidth = 340,
		cellAlign = "left",
		rowGap = "xxlarge",
		rows = rows,
	})
end

local function SizesStory()
	local rows: { MatrixGrid.MatrixGridRow } = {}
	for index, size in SIZE_ORDER do
		rows[index] = {
			label = MatrixGrid.matrixLabel(size),
			cells = {
				controlledSlider({
					label = "Volume",
					leading = MUTE,
					trailing = LOUD,
					size = size,
					width = SAMPLE_WIDTH,
				}),
			},
		}
	end

	return MatrixGrid.MatrixGrid({
		labelColumnWidth = 80,
		showHeader = false,
		columnHeaders = {},
		cellColumnWidth = 340,
		cellAlign = "left",
		rowGap = "xxlarge",
		rows = rows,
	})
end

local function NarrowTracksStory()
	local columnHeaders = {}
	local cells = {}
	for index, width in NARROW_WIDTHS do
		columnHeaders[index] = `{width} px`
		cells[index] = controlledSlider({
			leading = MUTE,
			trailing = LOUD,
			accessoryPlacement = DataSliderAccessoryPlacement.Sides,
			width = UDim.new(0, width),
		})
	end

	return MatrixGrid.MatrixGrid({
		showLabelColumn = false,
		columnHeaders = columnHeaders,
		cellColumnWidth = 380,
		headerTextAlign = "left",
		cellAlign = "left",
		rows = { { cells = cells } },
	})
end

local function DisabledStory()
	return controlledSlider({
		label = "Volume",
		leading = MUTE,
		trailing = LOUD,
		isDisabled = true,
		width = SAMPLE_WIDTH,
	})
end

return foundation.sections({
	summary = "A Slider with an optional label above the track and an accessory at each end of it",
	controls = {
		label = "Volume",
		leadingText = "Mute",
		leadingIcon = true,
		trailingText = "Loud",
		trailingIcon = true,
		accessoryPlacement = UILabs.Choose(PLACEMENT_ORDER),
		size = UILabs.Choose({ InputSize.Medium, InputSize.XSmall, InputSize.Small, InputSize.Large }),
		isDisabled = false,
		isContained = false,
		step = 0,
		width = 0,
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{
			name = "Usage",
			summary = "A single slider with text and icon accessories, and a range slider with text accessories",
			story = UsageStory,
		},
		{
			name = "Placements",
			summary = "Accessories below the track, beside it, or above it (Top hides the label)",
			story = PlacementsStory,
		},
		{ name = "Sizes", summary = "Slider's four sizes", story = SizesStory },
		{
			name = "Narrow tracks",
			summary = "Below 200 px of track, accessories with an icon show only the icon; below 120 px they hide",
			story = NarrowTracksStory,
		},
		{
			name = "Disabled",
			summary = "isDisabled stops input and dims the label and accessories with the track",
			story = DisabledStory,
		},
	},
})

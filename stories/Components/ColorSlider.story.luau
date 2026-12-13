local foundation = require("../foundation")
local VF = foundation.VF
local Vide = require("@game/ReplicatedStorage/Packages/Vide")
local UILabs = foundation.UILabs

local ColorSliderType = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/ColorSliderType")

type ColorSliderType = ColorSliderType.ColorSliderType

local SLIDER_WIDTH = UDim2.fromOffset(240, 0)

local TYPE_ORDER: { ColorSliderType } = { ColorSliderType.Hue, ColorSliderType.Alpha }

--- ColorSlider fills its parent's width, so each sample sits in a fixed-width row.
local function sample(props: { label: string, LayoutOrder: number, children: any })
	return VF.View({
		tag = "col gap-small auto-y",
		Size = SLIDER_WIDTH,
		LayoutOrder = props.LayoutOrder,
		children = {
			VF.Text({
				Text = props.label,
				tag = "auto-xy text-caption-medium content-muted",
				LayoutOrder = 1,
			}),
			VF.View({
				tag = "size-full-0 auto-y",
				LayoutOrder = 2,
				children = props.children,
			}),
		},
	})
end

local function PlaygroundStory(controls: { [string]: any })
	local hue = Vide.source(0)
	local alpha = Vide.source(1)

	return sample({
		label = "ColorSlider",
		LayoutOrder = 1,
		children = foundation.rebuildOn(controls.type, function(sliderType: ColorSliderType)
			local isAlpha = sliderType == ColorSliderType.Alpha
			local value: Vide.Source<number> = if isAlpha then alpha else hue
			return VF.ColorSlider({
				type = sliderType,
				value = value,
				baseColor = controls.baseColor,
				isDisabled = controls.isDisabled,
				onValueChanged = function(newValue: number)
					value(newValue)
				end,
				onDragStarted = foundation.action("onDragStarted"),
				onDragEnded = foundation.action("onDragEnded"),
			})
		end),
	})
end

local function HueAndAlphaStory()
	local hue = Vide.source(0.6)
	local alpha = Vide.source(0.5)

	return VF.View({
		tag = "col gap-large auto-xy",
		children = {
			sample({
				label = "Hue",
				LayoutOrder = 1,
				children = VF.ColorSlider({
					value = hue,
					onValueChanged = function(newValue: number)
						hue(newValue)
					end,
				}),
			}),
			sample({
				label = "Alpha",
				LayoutOrder = 2,
				children = VF.ColorSlider({
					type = ColorSliderType.Alpha,
					value = alpha,
					baseColor = function()
						return Color3.fromHSV(hue(), 1, 1)
					end,
					onValueChanged = function(newValue: number)
						alpha(newValue)
					end,
				}),
			}),
		},
	})
end

local function DisabledStory()
	return VF.View({
		tag = "col gap-large auto-xy",
		children = {
			sample({
				label = "Hue",
				LayoutOrder = 1,
				children = VF.ColorSlider({ value = 0.3, isDisabled = true }),
			}),
			sample({
				label = "Alpha",
				LayoutOrder = 2,
				children = VF.ColorSlider({
					type = ColorSliderType.Alpha,
					value = 0.7,
					baseColor = Color3.fromRGB(0, 162, 255),
					isDisabled = true,
				}),
			}),
		},
	})
end

return foundation.sections({
	summary = "ColorSlider picks a hue or alpha value from 0 to 1 along a color gradient track",
	controls = {
		type = UILabs.Choose(TYPE_ORDER),
		baseColor = Color3.fromRGB(0, 162, 255),
		isDisabled = false,
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{
			name = "Hue and alpha",
			summary = "An alpha slider fading in the color picked on a hue slider",
			story = HueAndAlphaStory,
		},
		{
			name = "Disabled",
			summary = "A disabled ColorSlider dims its gradient, hides its thumb and ignores input",
			story = DisabledStory,
		},
	},
})

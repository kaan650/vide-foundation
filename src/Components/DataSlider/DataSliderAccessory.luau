local Vide = require("../../Packages/Vide")

local BuilderIcons = require("../../Packages/BuilderIcons")
type IconVariant = BuilderIcons.IconVariant

local DataSliderAccessoryPlacement = require("../../Enums/DataSliderAccessoryPlacement")
local Icon = require("../Icon")
local Text = require("../Text")
local Types = require("../Types")
local View = require("../View")
local getDataSliderAccessoryForm = require("./getDataSliderAccessoryForm")
local named = require("../../Utility/named")
local useDataSliderAccessoryVariants = require("./useDataSliderAccessoryVariants")
local useTokens = require("../../Providers/Style/useTokens")

type DataSliderAccessoryPlacement = DataSliderAccessoryPlacement.DataSliderAccessoryPlacement
type DataSliderAccessoryForm = getDataSliderAccessoryForm.DataSliderAccessoryForm
type DataSliderAccessoryPosition = useDataSliderAccessoryVariants.DataSliderAccessoryPosition
type Value<T> = Types.Value<T>

export type DataSliderAccessoryProps = {
	text: () -> string?,
	icon: () -> string?,
	iconVariant: () -> IconVariant?,
	form: () -> DataSliderAccessoryForm,
	placement: () -> DataSliderAccessoryPlacement,
	position: DataSliderAccessoryPosition,
	-- Foundation fades a disabled accessory with the rest of the DataSlider.
	GroupTransparency: Value<number>?,
	LayoutOrder: number,
	testId: string,
}

--- One of a DataSlider's leading or trailing accessories: its icon in the Icon form or when it has no text, its text
--- otherwise.
local function DataSliderAccessory(props: DataSliderAccessoryProps): GuiObject
	local tokens = useTokens()

	local variantProps = Vide.derive(function()
		return useDataSliderAccessoryVariants(tokens(), props.placement(), props.position)
	end)
	local shownIcon = Vide.derive(function(): string?
		return if props.form() == "Icon" or props.text() == nil then props.icon() else nil
	end)
	local shownText = Vide.derive(function(): string?
		return if shownIcon() == nil then props.text() else nil
	end)

	return View({
		tag = function()
			return variantProps().container.tag
		end,
		GroupTransparency = props.GroupTransparency,
		LayoutOrder = props.LayoutOrder,
		testId = props.testId,
		children = {
			Vide.show(shownIcon, function(name: () -> string)
				return named(
					"Icon",
					Icon({
						name = name,
						variant = props.iconVariant :: any,
						LayoutOrder = 1,
						testId = `{props.testId}--icon`,
					})
				)
			end),
			Vide.show(shownText, function(text: () -> string)
				return named(
					"Text",
					Text({
						Text = text,
						tag = function()
							return variantProps().text.tag
						end,
						LayoutOrder = 2,
						testId = `{props.testId}--text`,
					})
				)
			end),
		},
	})
end

return DataSliderAccessory

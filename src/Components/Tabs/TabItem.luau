local Vide = require("../../Packages/Vide")

local BuilderIcons = require("../../Packages/BuilderIcons")

local Constants = require("../../Constants")
local FillBehavior = require("../../Enums/FillBehavior")
local InputSize = require("../../Enums/InputSize")
local StatusIndicatorShape = require("../../Enums/StatusIndicatorShape")
local StatusIndicatorVariant = require("../../Enums/StatusIndicatorVariant")
local TabItemAccessory = require("./TabItemAccessory")
local Text = require("../Text")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local named = require("../../Utility/named")
local rebuildOn = require("../../Utility/rebuildOn")
local useTabItemVariants = require("./useTabItemVariants")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")

type FillBehavior = FillBehavior.FillBehavior
type IconVariant = BuilderIcons.IconVariant
type InputSize = InputSize.InputSize
type ItemId = Types.ItemId
type StatusIndicatorShape = StatusIndicatorShape.StatusIndicatorShape
type StatusIndicatorVariant = StatusIndicatorVariant.StatusIndicatorVariant
type ColorStyleValue = Types.ColorStyleValue
type Value<T> = Types.Value<T>

export type TabsAccessory = TabItemAccessory.TabsAccessory

export type TabItemIcon = {
	name: string,
	variant: IconVariant?,
}

export type TabItemIndicator = {
	variant: StatusIndicatorVariant?,
	shape: StatusIndicatorShape?,
	value: Value<number?>?,
	max: number?,
}

export type TabItem = {
	id: ItemId,
	text: Value<string>,
	-- Accessory before the label: an icon name, or an icon, badge or status indicator. `icon` overrides it.
	leading: Value<(string | TabsAccessory)?>?,
	-- Accessory after the label: an icon name, or an icon, badge or status indicator. `indicator` overrides it.
	trailing: Value<(string | TabsAccessory)?>?,
	-- **DEPRECATED**: Use `leading` instead.
	icon: Value<(string | TabItemIcon)?>?,
	-- **DEPRECATED**: Use `trailing` instead.
	indicator: Value<TabItemIndicator?>?,
	isDisabled: Value<boolean?>?,
	-- Builds what is shown under the tabs while this tab is active. Called each time the tab becomes active.
	content: (() -> Types.Children)?,
	-- Receives the tab's interactive area.
	ref: ((GuiObject) -> ())?,
}

export type TabItemProps = {
	tab: () -> TabItem,
	isActive: () -> boolean,
	isDisabled: Value<boolean>,
	onActivated: (id: ItemId) -> (),
	size: () -> InputSize,
	fillBehavior: () -> FillBehavior,
	-- Receives the interactive area of each instance the tab is built as.
	interactiveRef: (GuiObject) -> (),
} & Types.CommonProps

type Accessories = { leading: TabsAccessory?, trailing: TabsAccessory? }

--- One tab of Tabs. A source `isDisabled` returns a source of the instance: a disabled tab is a CanvasGroup, so it
--- is rebuilt when the value changes, as React remounts it.
local function TabItem(props: TabItemProps): GuiObject | () -> GuiObject
	local tokens = useTokens()

	local variantProps = Vide.derive(function()
		return useTabItemVariants(tokens(), props.size(), props.fillBehavior() == FillBehavior.Fill)
	end)

	local function contentStyle(): ColorStyleValue
		local color = tokens().Color.Content
		return (if props.isActive() then color.Default else color.Emphasis) :: any
	end

	local function iconSize()
		return variantProps().icon.size
	end

	local accessories = Vide.derive(function(): Accessories
		local tab = props.tab()
		local leading, trailing = TabItemAccessory.resolve(
			Value.read(tab.leading),
			Value.read(tab.trailing),
			Value.read(tab.icon),
			Value.read(tab.indicator)
		)
		return { leading = leading, trailing = trailing }
	end)

	local function content(): GuiObject
		local leading = named(
			"Leading",
			TabItemAccessory.TabItemAccessory({
				accessory = function()
					return accessories().leading
				end,
				contentStyle = contentStyle,
				iconSize = iconSize,
				LayoutOrder = 1,
				testId = `{props.testId}--leading`,
			})
		)

		local text = Text({
			Text = function()
				return Value.read(props.tab().text)
			end,
			tag = function()
				return variantProps().text.tag
			end,
			LayoutOrder = 2,
		})
		text.Name = "Text"

		local trailing = named(
			"Trailing",
			TabItemAccessory.TabItemAccessory({
				accessory = function()
					return accessories().trailing
				end,
				contentStyle = contentStyle,
				iconSize = iconSize,
				LayoutOrder = 3,
				testId = `{props.testId}--trailing`,
			})
		)

		local view = View({
			LayoutOrder = 2,
			tag = function()
				return variantProps().content.tag
			end,
			children = {
				Value.bindProperty("Size", function()
					return variantProps().content.Size
				end),
				leading,
				text,
				trailing,
			},
		})
		view.Name = "Content"
		return view
	end

	local function build(isDisabled: boolean): GuiObject
		local interactive = View({
			LayoutOrder = 1,
			Size = UDim2.fromScale(1, 1),
			onActivated = function()
				props.onActivated(Vide.untrack(props.tab).id)
			end,
			selection = {
				Selectable = not isDisabled,
			},
			cursor = function()
				return {
					radius = UDim.new(0, 0),
					offset = 0,
					borderWidth = tokens().Stroke.Thicker,
				}
			end,
			isDisabled = isDisabled,
		})
		interactive.Name = "Interactive"
		props.interactiveRef(interactive)

		return View(withCommonProps(props, {
			tag = function()
				return variantProps().container.tag
			end,
			GroupTransparency = if isDisabled then Constants.DISABLED_TRANSPARENCY else nil,
			children = { interactive, content() },
		}) :: any)
	end

	return rebuildOn(props.isDisabled, build)
end

return TabItem

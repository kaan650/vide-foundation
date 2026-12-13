local Types = require("../Types")
local View = require("../View")
local useAnimatedHighlight = require("../../Utility/useAnimatedHighlight")
local useTokens = require("../../Providers/Style/useTokens")

type ItemId = Types.ItemId

export type NavigationBarActiveIndicatorProps = {
	activeItemId: () -> ItemId?,
	isVisible: () -> boolean,
	isCapsule: boolean,
	container: () -> GuiObject?,
	tabs: () -> { [ItemId]: GuiObject },
	-- Reads the sources whose change re-measures the active tab: the items and whether tabs have labels.
	dependencies: () -> (),
	testId: string,
}

--- The highlight that slides to NavigationBar's active tab: a bar along the top edge of a docked bar, a pill behind
--- the tab in a capsule.
local function NavigationBarActiveIndicator(props: NavigationBarActiveIndicatorProps): GuiObject
	local tokens = useTokens()
	local highlight = useAnimatedHighlight(props.activeItemId, props.container, props.tabs, props.dependencies)

	if props.isCapsule then
		return View({
			tag = "radius-circle bg-shift-200",
			Size = function()
				return UDim2.fromOffset(
					highlight.highlightWidth() + 2 * tokens().Size.Size_200,
					highlight.activeItemHeight()
				)
			end,
			Position = function()
				return UDim2.fromOffset(highlight.highlightPosition() - tokens().Size.Size_200, 0)
			end,
			Visible = props.isVisible,
			testId = props.testId,
		})
	end

	return View({
		tag = "radius-circle bg-system-contrast",
		Size = function()
			return UDim2.fromOffset(highlight.highlightWidth(), tokens().Size.Size_50)
		end,
		Position = function()
			return UDim2.fromOffset(highlight.highlightPosition(), 0)
		end,
		Visible = props.isVisible,
		ZIndex = 3,
		testId = props.testId,
	})
end

return NavigationBarActiveIndicator

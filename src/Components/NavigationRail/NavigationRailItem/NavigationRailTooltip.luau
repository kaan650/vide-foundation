local Constants = require("../../../Constants")
local Popover = require("../../Popover")
local PopoverSide = require("../../../Enums/PopoverSide")
local Radius = require("../../../Enums/Radius")
local Text = require("../../Text")
local Types = require("../../Types")
local View = require("../../View")
local isPluginSecurity = require("../../../Utility/isPluginSecurity")
local usePlugin = require("../../../Providers/Plugin/usePlugin")
local useScaledValue = require("../../../Utility/useScaledValue")
local useTokens = require("../../../Providers/Style/useTokens")

type ColorStyleValue = Types.ColorStyleValue

type NavigationRailTooltipProps = {
	anchor: GuiObject,
	isHovered: () -> boolean,
	-- The row text is not already on screen, so hover may open the panel. The panel stays mounted either way.
	noLabel: () -> boolean,
	testId: string,
	title: () -> string,
}

--* Tooltip anchors by wrapping its children. The row already exists, so this panel anchors Popover to it instead.
local function NavigationRailTooltipPanel(props: NavigationRailTooltipProps): any
	local tokens = useTokens()
	local tooltipMaxWidth = useScaledValue(Constants.TOOLTIP_MAX_WIDTH)
	local testId = props.testId

	local function Body(): GuiObject
		local title = Text({
			LayoutOrder = 1,
			Text = props.title,
			tag = "shrink auto-xy text-body-small text-truncate-end content-inverse-emphasis",
			testId = `{testId}--title`,
		})
		title.Name = "Title"

		local function size(name: string): () -> UDim
			return function()
				return UDim.new(0, (tokens().Size :: any)[name])
			end
		end

		local body = View({
			tag = "col gap-xsmall auto-xy",
			padding = {
				top = size("Size_100"),
				bottom = size("Size_150"),
				left = size("Size_150"),
				right = size("Size_150"),
			},
			sizeConstraint = {
				MaxSize = function()
					return Vector2.new(tooltipMaxWidth(), math.huge)
				end,
			},
			children = title,
		})
		body.Name = "Children"
		return body
	end

	return Popover.Root({
		isOpen = function()
			return props.isHovered() and props.noLabel()
		end,
		testId = testId,
		children = function()
			return {
				Popover.Anchor({
					anchorRef = props.anchor,
				}),
				Popover.Content({
					side = function()
						return {
							position = PopoverSide.Right,
							offset = tokens().Size.Size_200,
						}
					end,
					radius = Radius.Small,
					backgroundStyle = function(): ColorStyleValue
						return tokens().Inverse.Surface.Surface_0 :: ColorStyleValue
					end,
					selectionGroup = false,
					children = Body,
				}),
			}
		end,
	})
end

--- The tooltip a collapsed rail row shows on hover, holding the row's label.
local function NavigationRailTooltip(props: NavigationRailTooltipProps): any
	local _plugin, isPluginElevated = usePlugin()
	--* The Studio panel popover breaks when a hover tooltip opens and closes immediately.
	if isPluginSecurity() and isPluginElevated then
		return nil
	end

	return NavigationRailTooltipPanel(props)
end

return NavigationRailTooltip

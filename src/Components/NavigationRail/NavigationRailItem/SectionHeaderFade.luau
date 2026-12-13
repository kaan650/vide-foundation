local Types = require("../../Types")
local View = require("../../View")
local create = require("../../../Utility/create")
local named = require("../../../Utility/named")
local rebuildOn = require("../../../Utility/rebuildOn")

type Value<T> = Types.Value<T>

export type SectionHeaderFadeProps = {
	children: Types.Children?,
	-- How the stand-in frame reports size to an auto-sized host. Y keeps a full-width line.
	contentSize: Enum.AutomaticSize,
	-- True while the transparency is moving. The host is a CanvasGroup only then.
	isFading: () -> boolean,
	LayoutOrder: Value<number>?,
	tag: Types.Tags?,
	testId: string?,
	transparency: () -> number,
}

--- Fades `children` while a NavigationRail resize runs, then draws them in a Frame.
--* GroupTransparency is the only fade a divider has, and a settled CanvasGroup renders through a texture that softens
--* its content, so the host is a CanvasGroup only while `isFading`. The children live in a frame that moves to
--* whichever host is current, and its AutomaticSize lets an auto-sized host keep measuring them.
local function SectionHeaderFade(props: SectionHeaderFadeProps): GuiObject | () -> GuiObject
	local contentSize = props.contentSize
	local container = create("Frame")({
		Name = "StableContent",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticSize = contentSize,
		Size = if contentSize == Enum.AutomaticSize.Y then UDim2.fromScale(1, 0) else UDim2.fromOffset(0, 0),
		props.children,
	})

	return named(
		"Host",
		rebuildOn(props.isFading, function(isFading: boolean)
			local host = View({
				LayoutOrder = props.LayoutOrder,
				tag = props.tag,
				testId = props.testId,
				GroupTransparency = if isFading then props.transparency else nil,
			})
			container.Parent = host
			return host
		end)
	)
end

return SectionHeaderFade

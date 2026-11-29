local Vide = require("../../Packages/Vide")

local Types = require("../Types")
local Value = require("../../Utility/Value")
local create = require("../../Utility/create")
local getTestIdTag = require("../../Utility/getTestIdTag")
local named = require("../../Utility/named")
local tags = require("../../Utility/tags")
local useTokens = require("../../Providers/Style/useTokens")

type Value<T> = Types.Value<T>

export type BaseTileContentProps = {
	title: Types.Children,
	-- An instance, or a source of an instance or nil: the slot exists only while it has one.
	metadata: Types.Children?,
	contentAction: Types.Children?,
	footer: Types.Children?,
	isContained: Value<boolean>,
	onAbsoluteSizeChanged: ((instance: GuiObject) -> ())?,
	LayoutOrder: number,
	testId: string,
}

local FILL_WIDTH = UDim2.fromScale(1, 0)

--* React names an unkeyed host after its nearest keyed ancestor, so the slot's child takes the slot's name too.
local function slotFrame(name: string, layoutOrder: number, child: Types.Children): Frame
	return create("Frame")({
		Name = name,
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = layoutOrder,
		Size = FILL_WIDTH,
		named(name, child),
	})
end

local function metadataSlot(metadata: Types.Children?): any
	if type(metadata) == "function" then
		local read = metadata :: () -> any
		return Vide.show(function()
			return read() ~= nil
		end, function()
			return slotFrame("Metadata", 2, read)
		end)
	elseif metadata ~= nil then
		return slotFrame("Metadata", 2, metadata)
	end
	return nil
end

--- The title, metadata, content action and footer under a tile's media.
local function BaseTileContent(props: BaseTileContentProps): Frame
	local tokens = useTokens()

	local function contentGap(): number
		return tokens().Gap.Small
	end
	local function padding(): UDim
		return UDim.new(0, if Value.read(props.isContained) then tokens().Padding.Medium else tokens().Padding.Small)
	end
	local function containedPadding(): UDim?
		return if Value.read(props.isContained) then padding() else nil
	end
	local function contentActionWidth(): number
		return tokens().Size.Size_1200
	end

	local title = slotFrame("Title", 1, props.title)
	local metadata = metadataSlot(props.metadata)

	local footer = if props.footer ~= nil
		then create("Frame")({
			Name = "Footer",
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = 3,
			Size = FILL_WIDTH,
			tags(getTestIdTag(props.testId, "footer")),
			create("UIPadding")({
				Name = "Padding",
				PaddingTop = function()
					return UDim.new(0, contentGap())
				end,
			}),
			named("Content", props.footer),
		})
		else nil

	local body: { any }
	if props.contentAction ~= nil then
		body = {
			create("Frame")({
				Name = "Header",
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				LayoutOrder = 1,
				Size = FILL_WIDTH,
				create("UIListLayout")({
					Name = "Layout",
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = function()
						return UDim.new(0, contentGap())
					end,
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Top,
				}),
				create("Frame")({
					Name = "Text",
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					LayoutOrder = 1,
					Size = function()
						return UDim2.new(1, -(contentActionWidth() + contentGap()), 0, 0)
					end,
					create("UIListLayout")({
						Name = "Layout",
						FillDirection = Enum.FillDirection.Vertical,
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					title,
					metadata,
				}),
				create("Frame")({
					Name = "ContentAction",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					LayoutOrder = 2,
					Size = function()
						return UDim2.fromOffset(contentActionWidth(), tokens().Size.Size_800)
					end,
					tags(getTestIdTag(props.testId, "content-action")),
					named("Content", props.contentAction),
				}),
			}),
		}
	else
		--* Without a content action the title and metadata stack directly in the content list.
		body = { title, metadata }
	end

	local onAbsoluteSizeChanged = props.onAbsoluteSizeChanged

	return create("Frame")({
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = props.LayoutOrder,
		Size = FILL_WIDTH,
		tags(getTestIdTag(props.testId, "content")),
		if onAbsoluteSizeChanged
			then Vide.action(function(instance: Instance)
				local guiObject = instance :: GuiObject
				Vide.cleanup(guiObject:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					onAbsoluteSizeChanged(guiObject)
				end))
			end)
			else nil,
		create("UIPadding")({
			Name = "Padding",
			PaddingTop = padding,
			Value.bindProperty("PaddingBottom", containedPadding),
			Value.bindProperty("PaddingLeft", containedPadding),
			Value.bindProperty("PaddingRight", containedPadding),
		}),
		create("UIListLayout")({
			Name = "Layout",
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		footer,
		body,
	})
end

return BaseTileContent

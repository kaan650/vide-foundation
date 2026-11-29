local Vide = require("../../Packages/Vide")

local Avatar = require("../Avatar")
local AvatarSize = require("../../Enums/AvatarSize")
local ControlState = require("../../Enums/ControlState")
local Types = require("../Types")
local UserPresence = require("../../Enums/UserPresence")
local Value = require("../../Utility/Value")
local View = require("../View")
local create = require("../../Utility/create")
local getStateLayerStyle = require("../Interactable/getStateLayerStyle")
local named = require("../../Utility/named")
local useTokens = require("../../Providers/Style/useTokens")

type ColorStyleValue = Types.ColorStyleValue
type ControlState = ControlState.ControlState
type UserPresence = UserPresence.UserPresence
type Value<T> = Types.Value<T>

export type TilePlayerAvatarProps = {
	userId: Value<number>,
	userPresence: Value<UserPresence?>?,
	includeProfileFrame: Value<boolean?>?,
	backgroundStyle: Types.ColorStyle?,
	controlState: (() -> ControlState)?,
	testId: string,
}

local REFERENCE_SIZE = 100

--- Avatar only comes in fixed sizes, so this scales the largest one to fill its parent.
local function TilePlayerAvatar(props: TilePlayerAvatarProps): GuiObject
	local tokens = useTokens()

	--* Absolute sizes include any ancestor UIScale, so the width is measured against a reference of known offset size.
	local absoluteWidth = Vide.source(0)
	local ancestorScale = Vide.source(1)
	local function width(): number
		return absoluteWidth() / ancestorScale()
	end

	--* Avatar draws the in-experience ring outside its circle, and BaseTile clips the media well, so the avatar is
	--* inset by the stroke.
	local function ringWidth(): number
		return if Value.read(props.userPresence) == UserPresence.InExperience
			then tokens().Stroke.Thicker + tokens().Stroke.Standard
			else 0
	end
	local function outerSize(): number
		return tokens().Size.Size_2400 + ringWidth() * 2
	end

	local controlState = props.controlState
	--* Drawn over the headshot so the tile's hover and press tint the avatar, not the fill behind it.
	local stateLayer = if controlState
		then named(
			"StateLayer",
			View({
				tag = "size-full-full radius-circle",
				backgroundStyle = function(): ColorStyleValue
					return getStateLayerStyle(tokens(), nil, controlState()) :: ColorStyleValue
				end,
				ZIndex = 2,
				testId = `{props.testId}--state-layer`,
			})
		)
		else nil

	return View({
		Size = UDim2.fromScale(1, 1),
		onAbsoluteSizeChanged = function(instance: GuiObject)
			absoluteWidth(instance.AbsoluteSize.X)
		end,
		children = {
			named(
				"Reference",
				View({
					Size = UDim2.fromOffset(REFERENCE_SIZE, 0),
					onAbsoluteSizeChanged = function(instance: GuiObject)
						if instance.AbsoluteSize.X > 0 then
							ancestorScale(instance.AbsoluteSize.X / REFERENCE_SIZE)
						end
					end,
				})
			),
			named(
				"AvatarContainer",
				View({
					Size = function()
						local size = outerSize()
						return UDim2.fromOffset(size, size)
					end,
					padding = function()
						return UDim.new(0, ringWidth())
					end,
					children = {
						create("UIScale")({
							Name = "Scale",
							Scale = function()
								return width() / outerSize()
							end,
						}),
						named(
							"Avatar",
							Avatar({
								userId = props.userId,
								userPresence = props.userPresence :: any,
								includeProfileFrame = props.includeProfileFrame,
								size = AvatarSize.Pictogram,
								backgroundStyle = props.backgroundStyle or function(): ColorStyleValue
									return tokens().Color.Shift.Shift_200 :: ColorStyleValue
								end,
								testId = `{props.testId}--avatar`,
							})
						),
					},
				})
			),
			stateLayer,
		},
	})
end

return TilePlayerAvatar

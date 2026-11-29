local Types = require("../Types")
local Value = require("../../Utility/Value")
local create = require("../../Utility/create")
local getBaseTileMediaCorners = require("./getBaseTileMediaCorners")
local useTokens = require("../../Providers/Style/useTokens")

export type BaseTileMediaCornerProps = {
	-- Must match the tile's isContained.
	isContained: Types.Value<boolean?>?,
}

--- A UICorner that rounds the media element it is parented to like the tile's media well.
local function BaseTileMediaCorner(props: BaseTileMediaCornerProps): UICorner
	local tokens = useTokens()

	local function corners()
		return getBaseTileMediaCorners(tokens(), Value.read(props.isContained))
	end

	return create("UICorner")({
		TopLeftRadius = function()
			return corners().TopLeftRadius
		end,
		TopRightRadius = function()
			return corners().TopRightRadius
		end,
		BottomLeftRadius = function()
			return corners().BottomLeftRadius
		end,
		BottomRightRadius = function()
			return corners().BottomRightRadius
		end,
	})
end

return BaseTileMediaCorner

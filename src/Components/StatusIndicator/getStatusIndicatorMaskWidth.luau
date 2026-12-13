local Tokens = require("../../Providers/Style/Tokens")
type Tokens = Tokens.Tokens

--- Thickness of the stroke that cuts a StatusIndicator out of what it overlaps.
local function getStatusIndicatorMaskWidth(tokens: Tokens): number
	return tokens.Stroke.Thicker
end

return getStatusIndicatorMaskWidth

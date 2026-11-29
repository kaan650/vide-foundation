local useScreenSize = require("../Sheet/useScreenSize")
local useTokens = require("../../Providers/Style/useTokens")

--- The panel width, narrowed on small screens to leave a strip of the backdrop beside it, and the travel: the full
--- open-to-closed slide distance, including the margin and `outerBleed`. Both are sources.
local function useSurfaceWidth(
	width: () -> number,
	margin: () -> number,
	outerBleed: () -> number
): (() -> number, () -> number)
	local tokens = useTokens()
	local screenSize = useScreenSize()

	local function surfaceWidth(): number
		local maxWidth = math.max(screenSize().X - tokens().Size.Size_1200 - margin(), 0)
		return math.min(width(), maxWidth)
	end

	local function travel(): number
		return surfaceWidth() + margin() + outerBleed()
	end

	return surfaceWidth, travel
end

return useSurfaceWidth

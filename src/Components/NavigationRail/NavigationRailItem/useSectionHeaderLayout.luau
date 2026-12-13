local useTokens = require("../../../Providers/Style/useTokens")

--- The section header's animated pieces: the divider's fade-in transparency, the title row's size, and the size of
--- the frame that reveals a title-only divider. The title shrinks from the icon row to nothing while that divider
--- grows to padding-y-small around its line, so the rows below move with the rail.
local function useSectionHeaderLayout(
	collapseProgress: () -> number,
	isHeld: () -> boolean,
	heldWidth: () -> number?
): (() -> number, () -> UDim2, () -> UDim2)
	local tokens = useTokens()

	local function incomingTransparency(): number
		return 1 - collapseProgress()
	end

	local function titleSize(): UDim2
		local height = tokens().Size.Size_1000 * (1 - collapseProgress())
		local width = heldWidth()
		if isHeld() and width ~= nil then
			return UDim2.fromOffset(width, height)
		end
		return UDim2.new(1, 0, 0, height)
	end

	local function dividerRevealSize(): UDim2
		local current = tokens()
		local dividerHeight = current.Size.Size_200 * 2 + current.Stroke.Standard
		return UDim2.new(1, 0, 0, dividerHeight * collapseProgress())
	end

	return incomingTransparency, titleSize, dividerRevealSize
end

return useSectionHeaderLayout

local constants = require("./constants")
local useTokens = require("../../Providers/Style/useTokens")
local useViewportBreakpoint = require("../../Providers/Responsive/Hooks/useViewportBreakpoint")

--- The HeaderBar's height at the current viewport breakpoint, as a source. Call it while a component is being
--- created, under FoundationProvider.
local function useHeaderBarHeight(): () -> number
	local tokens = useTokens()
	local breakpoint = useViewportBreakpoint()
	return function()
		return (tokens().Size :: any)[`Size_{constants.SIZE_BY_BREAKPOINT[breakpoint()]}`]
	end
end

return useHeaderBarHeight

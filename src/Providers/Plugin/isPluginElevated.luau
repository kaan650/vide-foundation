--- Whether `plugin` can use elevated APIs such as the Panels component, which only internal plugins can.
local function isPluginElevated(plugin: Plugin): boolean
	local success = pcall(function()
		return (plugin :: any):GetPluginComponent("Panels")
	end)

	return success
end

return isPluginElevated

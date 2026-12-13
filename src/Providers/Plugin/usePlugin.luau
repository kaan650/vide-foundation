local PluginContext = require("./PluginContext")
local isPluginElevated = require("./isPluginElevated")

--- The plugin given to the PluginProvider, and whether it is elevated. Call it while the component is being created.
local function usePlugin(): (Plugin?, boolean)
	local plugin: Plugin? = PluginContext()
	if plugin then
		return plugin, isPluginElevated(plugin)
	end
	return nil, false
end

return usePlugin

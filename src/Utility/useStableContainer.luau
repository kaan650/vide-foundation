local Vide = require("../Packages/Vide")

local create = require("./create")

--- Returns a Folder owned by the calling scope and a function that parents it under the current host. Content in
--- the folder survives the host being rebuilt between a Frame and a CanvasGroup, as it is when GroupTransparency only
--- applies while animating: a settled CanvasGroup renders through a texture, which blurs text and edges. A Folder
--- adds no layout of its own, so the content sizes against the host.
local function useStableContainer(): (Folder, (host: GuiObject?) -> ())
	local container = create("Folder")({ Name = "Folder" })
	--* Unparented rather than destroyed, as Vide leaves unmounted UI to the garbage collector: an instance handed in
	--* through a prop (a Slot thumbnail) must still be usable when the caller mounts it again.
	Vide.cleanup(function()
		container.Parent = nil
	end)

	local function setHost(host: GuiObject?)
		container.Parent = host
	end

	return container, setHost
end

return useStableContainer

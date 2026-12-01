local mod = get_mod("Mourningstar_dialogue_improved")

local PACKAGES = {
	"packages/ui/hud/mission_speaker_popup/mission_speaker_popup",
}

local function get_reference_name()
	if not mod or type(mod.get_name) ~= "function" then
		return
	end

	local name = mod:get_name()

	if type(name) ~= "string" or name == "" then
		return
	end

	return "DMF/" .. name .. "_keep_loaded"
end

local function hold_package(package_name)
	local package_manager = Managers and Managers.package
	local application = Application

	if
		type(package_name) ~= "string"
		or package_name == ""
		or not package_manager
		or type(package_manager.reference_count) ~= "function"
		or type(package_manager.load) ~= "function"
		or not application
		or type(application.can_get_resource) ~= "function"
	then
		return
	end

	local reference_name = get_reference_name()

	if not reference_name or package_manager:reference_count(package_name, reference_name) > 0 then
		return
	end

	if not application.can_get_resource("package", package_name) then
		return
	end

	package_manager:load(package_name, reference_name)
end

local function hold_packages(packages)
	packages = packages or PACKAGES

	if type(packages) ~= "table" then
		return
	end

	for i = 1, #packages do
		hold_package(packages[i])
	end
end

return hold_packages

-- Mock client, part: what would taint the game's interface if an addon used it (M8.4b, SPEC-03 §4.6-§4.7): the old
-- drop-down menus and the new context menus of the interface code, and secure or menu frame templates. Each use is
-- written into Mock.taint (a list of "what"), which a test expects to stay empty (but SecureActionButtonTemplate, the one
-- protected template the addon uses on purpose since M21.8: 76_secure.lua follows it). The names are those of the interface
-- code, which the API dump does not list as C APIs; defining them here also makes test_api_boundary.lua refuse them in
-- any file of the addon. Threatwarden's own.
local Mock = ...

Mock.taint = {}
local function log(what) Mock.taint[#Mock.taint + 1] = what end

for _, name in ipairs({ "UIDropDownMenu_Initialize", "UIDropDownMenu_AddButton", "UIDropDownMenu_CreateInfo",
	"ToggleDropDownMenu", "CloseDropDownMenus", "EasyMenu" }) do
	_G[name] = function() log(name) end
end
MenuUtil = {
	CreateContextMenu = function() log("MenuUtil.CreateContextMenu") end,
}

local create = CreateFrame
function CreateFrame(objectType, name, parent, template)
	if type(template) == "string" and template ~= "SecureActionButtonTemplate" and (template:find("Secure", 1, true) or template:find("DropDown", 1, true)
		or template:find("Menu", 1, true)) then
		log("CreateFrame " .. template)
	end
	return create(objectType, name, parent, template)
end

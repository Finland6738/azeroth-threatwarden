-- News: the view the core opens (M25.3, SPEC-13 §6.1). Lua 5.1. Threatwarden's own.
--
-- It answers whether the window is on the screen: the core writes the version as seen only on a yes (WN-01). For now it only
-- answers: the window is M25.5 (News.Show, which takes the versions of News.Offer and draws the first), so the answer is no.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

-- Draws the versions of `list` and returns true once they are on the screen.
function News.Show(list, skipped)
	return false
end

local view = {}
News.view = view

function view.Open(request)
	local list, skipped = News.Offer(request)
	if #list == 0 then return false end
	return News.Show(list, skipped) == true
end

ns.WhatsNew.RegisterView(view)

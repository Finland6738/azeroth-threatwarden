-- Offer: which of the versions kept in the folder an opening shows (M25.3, SPEC-13 §4.2). Lua 5.1. Threatwarden's own.
-- Pure: no frame, no game API, nothing saved.
--
--   News.RELEASES            the versions, the newest first: { version, items = { ... } } (Data/Releases.lua, M25.4)
--   News.Offer(request)      the versions to show, the newest first, and whether the older ones were *skipped* (else they are
--                            just other versions: it is not known what the player had before). request = { running, seen,
--                            byHand } as Data/WhatsNew.lua gives it
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.RELEASES = News.RELEASES or {}

function News.Offer(request)
	local Compare = ns.WhatsNew.Compare
	local seen = request.seen or ""
	local since = not request.byHand and seen ~= ""   -- by itself, and the last version seen is known: only the newer ones
	local list = {}
	for _, release in ipairs(News.RELEASES) do
		-- a version without items has nothing to say; one above the version that runs is ignored
		if #release.items > 0 and not (request.running and Compare(release.version, request.running) > 0)
			and not (since and Compare(release.version, seen) <= 0) then
			list[#list + 1] = release
		end
	end
	return list, since and #list > 1
end

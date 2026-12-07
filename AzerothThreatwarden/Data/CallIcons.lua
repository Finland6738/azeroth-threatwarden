-- CallIcons: the call icons of the loose mobs (SPEC-10 §16; M18; ADR 0027). Lua 5.1. Threatwarden's own. No frame.
--
-- M18.3 holds the glossary's order only; M18.4 adds the choice of the icon. An icon is its id here and its INDEX in
-- ORDER (what travels between the parts of the addon). Everything else is found from the id: the word the group says
-- is the locale key CALL_ICON_<ID IN CAPITALS> of Locales/ (no name is written anywhere else), the shape is the cell
-- <id> of Assets.callIcons (UI/Assets.lua), the colour is the token call-<id> of UI/Theme.lua.
--
-- THE ORDER IS A PACT BETWEEN CLIENTS (SPEC-10 §16.4): two players whose copies of the addon differ in it, or in the
-- number of icons, see different icons on the same mobs. It changes only with a new version, written in the changelog
-- and the manual; no setting changes it. The proposed answer to SPEC-09 Q102.
local ADDON_NAME, ns = ...
ns = ns or {}

local CallIcons = {}
ns.CallIcons = CallIcons
if ns.addon then ns.addon.CallIcons = CallIcons end   -- also reachable from tests

CallIcons.ORDER = { "flame", "wave", "leaf", "bolt", "bell", "key", "feather", "hammer", "tower", "horn", "rose",
	"snow" }

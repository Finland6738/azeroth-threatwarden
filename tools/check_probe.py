"""Offline checks of the probe addon (tools/probe/AzTw_Probe), run by tools/check_docs.py.

  1. Every Lua file of the probe compiles as Lua 5.1: with lupa (lupa.lua51) or with a Lua 5.1 `luac`. When neither is
     installed the syntax check is skipped with a notice (CI installs lupa and uses --require, so it never skips).
  2. The TOC declares "## Interface: 16001" and AzTw_ProbeDB, and lists exactly the Lua files of the folder.
  3. The probe is never distributed: .pkgmeta ignores tools/.
  4. The probe never writes a CVar or a setting (PRB-04), and P13 (Checks_PreAggro.lua, M13.2) never asks a position,
     a distance or an interaction range (SPEC-07 PA-03): the code of those files, without comments, never names them.
  5. P14 (Checks_Plates.lua, M14.2) touches no CVar at all, and on a game frame does only what the alpha trial of
     SPEC-10 5.1-5.2 does: SetAlpha, hooksecurefunc on "SetAlpha" and HookScript on "OnShow", each hook named once and
     all of them between the "trial: begin" and "trial: end" lines; never SetParent, ClearAllPoints, SetPoint, Hide,
     Show or another call that moves, re-parents, shows, hides or unregisters a frame, and never rawset. No other file
     of the probe names SetAlpha or HookScript.
  6. P15 (Checks_Spells.lua, M16.2) never casts a spell, uses an action, changes a form or targets a unit, and hands a
     cooldown object to a widget only in its swirl trial: SetCooldownFromDurationObject named once, between the
     "draw: begin" and "draw: end" lines. No other file of the probe names it.
  7. P16 (Checks_Tactics.lua, M17.2) never casts, uses, targets or writes anything (the list of P15, a frame created,
     a raid marker set), never asks a position, an interaction distance or a speed (SPEC-04 TA-07), and never keeps a
     distance: UnitDistanceSquared is named once, between the "distance: begin" and "distance: end" lines, and the
     variable `distance` appears only there, in its declaration from Call(...), in kindOnly(distance) and in
     `distance = nil`.
  8. P17 (Checks_Identity.lua, M18.2) never casts, targets, writes, sends or asks a position (the list of P16, plus the
     calls that send a message and UnitTokenFromGUID), and keeps the GUID in memory only: UnitGUID is named once,
     between the "guid: begin" and "guid: end" lines; outside them no name starts with `guid`; inside them nothing
     saves, logs, counts or prints (no Probe, store, bump, sub, logLine, out, print, AzTw_ProbeDB) and no `return`
     names a `guid` variable.
  9. P18 (Checks_Languages.lua, M19.3) never casts, targets, sends or reads a name (the list of P15, the calls that
     send a message, and UnitName, GetRealmName, UnitGUID and the other calls that give a name or an identity), and
     never writes a font object of the game: SetFont is named once (the helper used on the probe's own font strings),
     SetFontObject only with the probe's own family, CreateFontFamily looked up once (rawget) and never called by
     its name, and no line that names a game font object
     (GameFont..., ChatFont..., SystemFont..., NumberFont...) calls a Set... method.
 10. P19 (Checks_Ranges.lua, M21.2) never casts, uses an item, targets, writes, reads a name or asks a position or a
     speed, and keeps no distance (no name with "distance", "band", "lo" or "hi"; `yards` only between the
     "note: begin" and "note: end" lines, which read the owner's text and ask the game nothing). The item and the
     interaction question are named once each, between the "asks: begin" and "asks: end" lines, in one function that
     starts with the combat check (calm(): InCombatLockdown and UnitAffectingCombat both readable and false); only the
     combat trial passes it, with `true` as the last argument, between the "combat: begin" and "combat: end" lines, and
     only `/atwp run P19 combat` starts the trial. No other file of the probe names those two questions, except the
     census of P1 and P20.
 11. P20 (Checks_Group.lua, M22.2) keeps the rules of P19 (the same guarded question, the same trial, on the group
     members) and these: no plate is measured, by no call (GetCenter, GetLeft, GetScaledRect, GetPoint, Intersects,
     IsMouseOver...); GetRect is named once, between the "frames: begin" and "frames: end" lines, which name no
     nameplate, and only answer() sees its result; no method that writes a frame. UnitPosition is named once, between
     the "position: begin" and "position: end" lines, in a function that starts by refusing who is not a group member
     (isMember(): player, party1-4, raid1-40); there the coordinates meet no arithmetic, nothing is saved, logged or
     printed, and only kinds are returned. No other file of the probe names UnitPosition or
     IsNamePlateUnitBehindCamera, except the census of P1.

self_test() breaks the rules of P19 and P20 one by one, on copies of their files in memory: each must be refused.

Usage: python -I -X utf8 tools/check_probe.py [--require]
  --require   fail, instead of skipping, when no Lua 5.1 compiler is available.
"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROBE = os.path.join(ROOT, "tools", "probe", "AzTw_Probe")
# Functions that write a CVar or a game setting: no file of the probe names them (PRB-04).
SETTING_WRITERS = ("SetCVar", "SetCVarBitfield", "ResetCVar", "ConsoleExec", "SetBinding", "SaveBindings")
# P13 never asks where a unit is or how far (SPEC-07 PA-03, SPEC-08 P13).
P13_FILE = "Checks_PreAggro.lua"
P13_NEVER = ("UnitPosition", "UnitDistanceSquared", "CheckInteractDistance", "UnitInRange")
# P14 never moves, re-parents, shows, hides, unregisters or writes a field of a game frame (SPEC-10 5.1, SPEC-08 P14).
P14_FILE = "Checks_Plates.lua"
P14_NEVER = ("SetParent", "ClearAllPoints", "SetPoint", "SetAllPoints", "Hide", "Show", "SetShown",
             "UnregisterAllEvents", "UnregisterEvent", "SetScript", "SetScale", "EnableMouse", "SetHitTestPoints",
             "SetAllHitTestPoints", "SetFrameStrata", "SetFrameLevel", "rawset")
# What the alpha trial writes on a game frame: only between the two markers, and nowhere else in the probe.
TRIAL_WRITES = ("SetAlpha", "hooksecurefunc", "HookScript")
TRIAL_BEGIN, TRIAL_END = "-- trial: begin", "-- trial: end"
# P15 reads the character's spells and never acts with them (SPEC-08 P15): the abilities are used by the owner.
P15_FILE = "Checks_Spells.lua"
P15_NEVER = ("CastSpell", "CastSpellByID", "CastSpellByName", "CastShapeshiftForm", "CancelShapeshiftForm",
             "CancelSpellByID", "SpellStopCasting", "SpellStopTargeting", "UseAction", "PickupSpell", "PickupAction",
             "PlaceAction", "RunMacro", "RunMacroText", "TargetUnit", "ToggleSpellAutoCast",
             "SetSpellAutoCastEnabled", "hooksecurefunc", "rawset")
DRAW_WRITE = "SetCooldownFromDurationObject"
DRAW_BEGIN, DRAW_END = "-- draw: begin", "-- draw: end"
# P16 reads casts, ranges, auras and creature types and never acts (SPEC-08 P16, SPEC-04 TA-07).
P16_FILE = "Checks_Tactics.lua"
P16_NEVER = P15_NEVER + ("UnitPosition", "CheckInteractDistance", "ClosestUnitPosition", "GetUnitSpeed",
                         "IsNamePlateUnitBehindCamera", "C_Minimap", "CreateFrame", "SetRaidTarget", "FocusUnit",
                         "ClearFocus", "AssistUnit", "ClearTarget", "TargetNearestEnemy", "TargetLastTarget")
DISTANCE_CALL = "UnitDistanceSquared"
DISTANCE_BEGIN, DISTANCE_END = "-- distance: begin", "-- distance: end"
# The only lines where the variable `distance` may appear, all inside the distance section.
DISTANCE_LINES = (r"^\s*local\s+\w+\s*,\s*distance\s*,[\w\s,]*=\s*Call\(", r"kindOnly\(distance\)",
                  r"^\s*distance\s*=\s*nil\s*$")
# P17 reads the identity of the enemy plates and never acts or sends (SPEC-08 P17, ADR 0001, ADR 0027).
P17_FILE = "Checks_Identity.lua"
P17_NEVER = P16_NEVER + ("UnitTokenFromGUID", "SendAddonMessage", "SendChatMessage", "C_ChatInfo",
                         "RegisterAddonMessagePrefix", "SendAddonMessageLogged")
GUID_CALL = "UnitGUID"
GUID_BEGIN, GUID_END = "-- guid: begin", "-- guid: end"
GUID_NAME = re.compile(r"(?<![\w])guid\w*")
# What the guid section never names: everything that saves, logs, counts or prints.
GUID_SECTION_NEVER = ("Probe", "store", "bump", "bumpCapped", "sub", "logLine", "out", "print", "AzTw_ProbeDB")
# P18 reads the client's languages and fonts and never acts, sends, reads a name or writes a game font (SPEC-08 P18).
P18_FILE = "Checks_Languages.lua"
P18_NEVER = P15_NEVER + ("SendAddonMessage", "SendChatMessage", "C_ChatInfo", "RegisterAddonMessagePrefix",
                         "SendAddonMessageLogged", "UnitName", "UnitFullName", "UnitNameUnmodified", "GetRealmName",
                         "GetNormalizedRealmName", "GetGuildInfo", "UnitGUID", "UnitTokenFromGUID", "BNGetInfo",
                         "GetUnitName", "SetRaidTarget", "CreateFont")
# P19 asks the range questions of the enemy plates and never acts or learns how far a mob is (SPEC-08 P19, ADR 0031).
P19_FILE = "Checks_Ranges.lua"
P19_NEVER = tuple(n for n in P16_NEVER if n != "CheckInteractDistance") + (
    "UnitDistanceSquared", "UnitInRange", "UseItemByName", "UseContainerItem", "UseInventoryItem", "EquipItemByName",
    "C_Container", "PickupItem", "PickupInventoryItem", "CastSpellOnUnit", "StartAttack", "InteractUnit",
    "FollowUnit", "StartDuel", "SendAddonMessage", "SendAddonMessageLogged", "SendChatMessage", "C_ChatInfo",
    "RegisterAddonMessagePrefix", "UnitName", "UnitFullName", "UnitNameUnmodified", "GetUnitName", "UnitGUID",
    "UnitTokenFromGUID")
# P20 asks the camera's side of a plate, the ranges and the positions of the group members, and reads the group frames
# (SPEC-08 P20, SPEC-09 Q134): never where a plate is, never the position of anybody else.
P20_FILE = "Checks_Group.lua"
P20_FRAME_WRITES = ("SetPoint", "ClearAllPoints", "SetAllPoints", "SetAlpha", "Hide", "Show", "SetShown", "SetParent",
                    "SetScale", "SetScript", "HookScript", "SetFrameStrata", "SetFrameLevel", "EnableMouse", "SetSize",
                    "SetWidth", "SetHeight", "UnregisterEvent", "UnregisterAllEvents")
P20_MEASURES = ("GetCenter", "GetLeft", "GetRight", "GetTop", "GetBottom", "GetScaledRect", "GetBoundsRect", "GetPoint",
                "GetPointByName", "GetNumPoints", "GetSize", "GetWidth", "GetHeight", "Intersects", "IsMouseOver",
                "IsMouseMotionFocus", "GetCursorPosition", "GetMouseFoci", "GetNamePlateSize", "SetHitTestPoints")
P20_NEVER = tuple(n for n in P19_NEVER if n not in ("UnitPosition", "UnitInRange", "IsNamePlateUnitBehindCamera")) + \
    P20_FRAME_WRITES + P20_MEASURES
P20_ONLY = ("UnitPosition", "IsNamePlateUnitBehindCamera")  # no other file of the probe asks them
FRAMES_BEGIN, FRAMES_END = "-- frames: begin", "-- frames: end"
POSITION_BEGIN, POSITION_END = "-- position: begin", "-- position: end"
IS_MEMBER = '''local function isMember(unit)
    if IsSecret(unit) or type(unit) ~= "string" then
        return false
    end
    return unit == "player" or unit:find("^party[1-4]$") ~= nil or unit:find("^raid%d%d?$") ~= nil
end
'''
POSITION_GUARD = re.compile(r'local function readPosition\(unit\)\n\s*if not isMember\(unit\) then\n'
                            r'\s*return "not a member", "not a member", "map unknown"\n\s*end\n')
POSITION_ASK = '''    for i, token in ipairs({ unit, "player" }) do
        local ok, x, y, _, map = Call(rawget(_G, "UnitPosition"), token)
'''
POSITION_RETURNS = ('return answer(ok, x)', 'return "secret"', 'return "readable"',
                    'return x == nil and "nil" or "not numbers"',
                    'return "not a member", "not a member", "map unknown"', 'return kinds[1], kinds[2], same')
RANGE_CALLS = ("IsItemInRange", "CheckInteractDistance")  # what combat may block: asked in one guarded function
ASKS_BEGIN, ASKS_END = "-- asks: begin", "-- asks: end"
COMBAT_BEGIN, COMBAT_END = "-- combat: begin", "-- combat: end"
NOTE_BEGIN, NOTE_END = "-- note: begin", "-- note: end"
ASKS_GUARD = re.compile(r'^\s*local function askGuarded\(kind, id, unit, inTrial\)\n'
                        r'\s*if not calm\(\) and not \(inTrial and trialMay\(unit, kind\)\) then\n'
                        r'\s*return "combat"\n\s*end\n')
CALM = re.compile(r'local function calm\(\)\n'
                  r'\s*return answer\(Call\(rawget\(_G, "InCombatLockdown"\)\)\) == "false"\n'
                  r'\s*and answer\(Call\(rawget\(_G, "UnitAffectingCombat"\), "player"\)\) == "false"\nend\n')
GAME_FONT_OBJECT = re.compile(r"(?<![\w])(?:GameFont|ChatFont|SystemFont|NumberFont)\w*")


def lupa_compiler():
    try:
        from lupa import lua51
    except ImportError:
        return None
    load = lua51.LuaRuntime().eval(
        "function(source, name) local fn, err = loadstring(source, name) if fn then return nil end return err end")
    return lambda path, name: load(read(path), "@" + name)


def luac_compiler():
    for exe in ("luac5.1", "luac"):
        found = shutil.which(exe)
        if not found:
            continue
        version = subprocess.run([found, "-v"], capture_output=True, text=True)
        if "Lua 5.1" not in version.stdout + version.stderr:   # a newer luac accepts syntax the game refuses
            continue

        def compile_file(path, name, luac=found):
            proc = subprocess.run([luac, "-p", path], capture_output=True, text=True)
            return None if proc.returncode == 0 else proc.stderr.strip()
        return compile_file
    return None


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def code_only(source):
    """Lua source without comments (long comments, then line comments), so that a comment may name what code never
    calls. Strings stay: a name inside a string (rawget(_G, "SetCVar")) still counts."""
    source = re.sub(r"--\[(=*)\[.*?\]\1\]", "", source, flags=re.S)
    return re.sub(r"--[^\n]*", "", source)


def names_used(source, names):
    code = code_only(source)
    return [name for name in names if re.search(r"(?<![\w])" + name + r"(?![\w])", code)]


def check_p14(problems, source):
    name = P14_FILE
    for used in names_used(source, P14_NEVER):
        problems.append(f"{name}: names {used}: P14 never moves, shows, hides or rewrites a game frame (SPEC-10 5.1)")
    cvar = re.search(r"\w*CVar\w*", code_only(source))
    if cvar:
        problems.append(f"{name}: names {cvar.group(0)}: P14 never reads or writes a CVar (PRB-04)")
    lines = source.splitlines()
    begins = [i for i, line in enumerate(lines) if line.strip().startswith(TRIAL_BEGIN)]
    ends = [i for i, line in enumerate(lines) if line.strip().startswith(TRIAL_END)]
    if len(begins) != 1 or len(ends) != 1 or begins[0] > ends[0]:
        problems.append(f"{name}: needs exactly one '{TRIAL_BEGIN}' line before one '{TRIAL_END}' line")
        return
    inside = "\n".join(lines[begins[0]:ends[0] + 1])
    outside = "\n".join(lines[:begins[0]] + lines[ends[0] + 1:])
    for used in names_used(outside, TRIAL_WRITES):
        problems.append(f"{name}: names {used} outside the alpha trial section")
    code = code_only(inside)
    hooks = [line for line in code.splitlines() if re.search(r"(?<![\w])hooksecurefunc(?![\w])", line)]
    scripts = [line for line in code.splitlines() if re.search(r"(?<![\w])HookScript(?![\w])", line)]
    if len(hooks) != 1 or '"SetAlpha"' not in hooks[0]:
        problems.append(f"{name}: hooksecurefunc must be named once, on the UnitFrame's \"SetAlpha\" (SPEC-10 5.2)")
    if len(scripts) != 1 or '"OnShow"' not in scripts[0]:
        problems.append(f"{name}: HookScript must be named once, on \"OnShow\" (SPEC-10 5.2)")


def marked_section(problems, name, source, begin, end):
    """(inside, outside) of the only begin...end section of a file, or None after a problem."""
    lines = source.splitlines()
    begins = [i for i, line in enumerate(lines) if line.strip().startswith(begin)]
    ends = [i for i, line in enumerate(lines) if line.strip().startswith(end)]
    if len(begins) != 1 or len(ends) != 1 or begins[0] > ends[0]:
        problems.append(f"{name}: needs exactly one '{begin}' line before one '{end}' line")
        return None
    return "\n".join(lines[begins[0]:ends[0] + 1]), "\n".join(lines[:begins[0]] + lines[ends[0] + 1:])


def check_p15(problems, source):
    name = P15_FILE
    for used in names_used(source, P15_NEVER):
        problems.append(f"{name}: names {used}: P15 never casts, uses, targets or hooks anything (SPEC-08 P15)")
    parts = marked_section(problems, name, source, DRAW_BEGIN, DRAW_END)
    if parts is None:
        return
    inside, outside = parts
    if names_used(outside, (DRAW_WRITE,)):
        problems.append(f"{name}: names {DRAW_WRITE} outside the swirl trial section")
    pattern = r"(?<![\w])" + DRAW_WRITE + r"(?![\w])"
    uses = [line for line in code_only(inside).splitlines() if re.search(pattern, line)]
    if len(uses) != 1:
        problems.append(f"{name}: {DRAW_WRITE} must be named once, in the swirl trial (ADR 0024 point 3)")


def check_p16(problems, source):
    name = P16_FILE
    for used in names_used(source, P16_NEVER):
        problems.append(f"{name}: names {used}: P16 never casts, targets, writes or asks a position (SPEC-08 P16)")
    parts = marked_section(problems, name, source, DISTANCE_BEGIN, DISTANCE_END)
    if parts is None:
        return
    inside, outside = parts
    word = re.compile(r"(?<![\w])distance(?![\w])")
    if names_used(outside, (DISTANCE_CALL,)) or word.search(code_only(outside)):
        problems.append(f"{name}: names {DISTANCE_CALL} or the variable distance outside the distance section")
    calls = [line for line in code_only(inside).splitlines() if re.search(r"(?<![\w])" + DISTANCE_CALL + r"(?![\w])",
                                                                          line)]
    if len(calls) != 1:
        problems.append(f"{name}: {DISTANCE_CALL} must be named once, in the distance section (SPEC-08 P16)")
    found = [False] * len(DISTANCE_LINES)
    for line in code_only(inside).splitlines():
        if not word.search(line):
            continue
        matches = [i for i, pattern in enumerate(DISTANCE_LINES) if re.search(pattern, line)]
        if not matches or len(word.findall(line)) != 1:
            problems.append(f"{name}: the distance is used beyond its kind: {line.strip()} (SPEC-08 P16)")
        for i in matches:
            found[i] = True
    if not all(found):
        problems.append(f"{name}: the distance section must read the distance, keep only kindOnly(distance) and "
                        "drop it (distance = nil)")


def check_p17(problems, source):
    name = P17_FILE
    for used in names_used(source, P17_NEVER):
        problems.append(f"{name}: names {used}: P17 never casts, targets, writes, sends or asks a position "
                        "(SPEC-08 P17)")
    parts = marked_section(problems, name, source, GUID_BEGIN, GUID_END)
    if parts is None:
        return
    inside, outside = parts
    if names_used(outside, (GUID_CALL,)):
        problems.append(f"{name}: names {GUID_CALL} outside the guid section")
    found = GUID_NAME.search(code_only(outside))
    if found:
        problems.append(f"{name}: names {found.group(0)} outside the guid section: the GUID stays in memory there "
                        "(SPEC-08 P17)")
    code = code_only(inside)
    calls = [line for line in code.splitlines() if re.search(r"(?<![\w])" + GUID_CALL + r"(?![\w])", line)]
    if len(calls) != 1:
        problems.append(f"{name}: {GUID_CALL} must be named once, in the guid section (SPEC-08 P17)")
    for used in names_used(inside, GUID_SECTION_NEVER):
        problems.append(f"{name}: the guid section names {used}: it never saves, logs, counts or prints (SPEC-08 P17)")
    for line in code.splitlines():
        if re.search(r"(?<![\w])return(?![\w])", line) and GUID_NAME.search(line):
            problems.append(f"{name}: the guid section returns a GUID: {line.strip()} (SPEC-08 P17)")


def check_p18(problems, source):
    name = P18_FILE
    for used in names_used(source, P18_NEVER):
        problems.append(f"{name}: names {used}: P18 never casts, targets, sends or reads a name (SPEC-08 P18)")
    lines = code_only(source).splitlines()

    def naming(call):
        return [line for line in lines if re.search(r"(?<![\w])" + call + r"(?![\w])", line)]
    if len(naming("SetFont")) != 1:
        problems.append(f"{name}: SetFont must be named once, in the helper used on the probe's own font strings "
                        "(SPEC-08 P18)")
    for line in naming("SetFontObject"):
        if "familyObject" not in line:
            problems.append(f"{name}: SetFontObject only takes the probe's own family: {line.strip()} (SPEC-08 P18)")
    lookups = [line for line in lines if 'rawget(_G, "CreateFontFamily")' in line]
    if len(lookups) != 1 or any(re.search(r"(?<![\w])CreateFontFamily\s*\(", line) for line in lines):
        problems.append(f"{name}: CreateFontFamily is looked up once and called once, for the probe's own family "
                        "(SPEC-08 P18)")
    for line in lines:
        if GAME_FONT_OBJECT.search(line) and re.search(r"[:.]\s*Set\w*", line):
            problems.append(f"{name}: writes a font object of the game: {line.strip()} (SPEC-08 P18, PRB-04)")


def check_p19(problems, source):
    name = P19_FILE
    for used in names_used(source, P19_NEVER):
        problems.append(f"{name}: names {used}: P19 never casts, uses, targets, writes, reads a name or asks a "
                        "position (SPEC-08 P19)")
    note = check_questions(problems, source, name, "P19")
    if note is None:
        return
    if names_used(note[1], ("yards",)):
        problems.append(f"{name}: names yards outside the owner's note: the probe reads no distance (SPEC-08 P19)")


def check_questions(problems, source, name, check_id):
    """What P19 and P20 share: no distance, the guarded question, the trial, the owner's note. Returns the note part."""
    spec = f"SPEC-08 {check_id}"
    code = code_only(source)
    for used in sorted(set(re.findall(r"\w*[Dd]istance\w*", code)) - {"CheckInteractDistance"}) + \
            names_used(source, ("band", "lo", "hi")):
        problems.append(f"{name}: names {used}: {check_id} keeps the kinds of the answers, never how far a unit is "
                        f"({spec}, ADR 0031)")
    asks = marked_section(problems, name, source, ASKS_BEGIN, ASKS_END)
    combat = marked_section(problems, name, source, COMBAT_BEGIN, COMBAT_END)
    note = marked_section(problems, name, source, NOTE_BEGIN, NOTE_END)
    if asks is None or combat is None or note is None:
        return None

    inside = code_only(asks[0])
    for call in RANGE_CALLS:
        if names_used(asks[1], (call,)):
            problems.append(f"{name}: names {call} outside the guarded question (askGuarded, {spec})")
        if len(re.findall(r"(?<![\w])" + call + r"(?![\w])", inside)) != 1:
            problems.append(f"{name}: {call} must be named once, in the guarded question ({spec})")
    if not ASKS_GUARD.match(inside.lstrip("\n")) or len(re.findall(r"(?<![\w])function(?![\w])", inside)) != 1:
        problems.append(f"{name}: the guarded question must be one function that starts with the combat check "
                        "(SPEC-11 RB-05)")
    if not CALM.search(code) or len(re.findall(r"(?<![\w])calm\s*=|function calm(?![\w])", code)) != 1:
        problems.append(f"{name}: calm() must be InCombatLockdown and UnitAffectingCombat, both readable and false "
                        "(SPEC-11 RB-05)")

    outside = code_only(combat[1])
    for args in re.findall(r"(?<!function )(?<![\w])askGuarded\(([^()]*)\)", outside):
        if args.count(",") != 2:
            problems.append(f"{name}: askGuarded({args}) passes the combat check outside the trial ({spec})")
    if len(re.findall(r"(?<![\w])askGuarded(?![\w])", outside)) != \
            len(re.findall(r"(?<![\w])askGuarded\([^()]*\)", outside)):
        problems.append(f"{name}: askGuarded is only called, with plain arguments, outside the trial ({spec})")
    if re.search(r"(?<![\w.])trial\s*=\s*\{", outside) or \
            len(re.findall(r"(?<![\w.])trial\s*=\s*\{", code_only(combat[0]))) != 1:
        problems.append(f"{name}: the trial is started once, in its own section ({spec})")
    if not re.search(r'if what == "combat" then\n\s*startTrial\(\)\n', outside) or \
            len(re.findall(r"(?<![\w])startTrial(?![\w])", code)) != 2:
        problems.append(f"{name}: only /atwp run {check_id} combat starts the trial ({spec})")

    for used in names_used(note[0], ("Call", "API", "rawget", "pcall", "askGuarded", "askSpell")):
        problems.append(f"{name}: the owner's note names {used}: it reads the owner's text only ({spec})")
    return note


def check_p20(problems, source):
    name = P20_FILE
    for used in names_used(source, P20_NEVER):
        problems.append(f"{name}: names {used}: P20 never measures a plate, writes a frame, casts, uses, targets or "
                        "reads a name (SPEC-08 P20)")
    check_questions(problems, source, name, "P20")
    frames = marked_section(problems, name, source, FRAMES_BEGIN, FRAMES_END)
    position = marked_section(problems, name, source, POSITION_BEGIN, POSITION_END)
    if frames is None or position is None:
        return

    # GetRect: the group frames only, and nothing but the kind of the answer.
    if names_used(frames[1], ("GetRect",)):
        problems.append(f"{name}: names GetRect outside the group frames section (SPEC-08 P20)")
    inside = code_only(frames[0])
    if len(re.findall(r"GetRect", inside)) != 1 or 'local rectangle = answer(method(frame, "GetRect"))' not in inside:
        problems.append(f"{name}: GetRect must be asked once, straight into answer(): only its kind is kept "
                        "(SPEC-08 P20)")
    if re.search(r"name_?plate", inside, re.I) or names_used(inside, ("plates", "GetNamePlateForUnit")):
        problems.append(f"{name}: the group frames section names a nameplate: no plate is measured (SPEC-11 DR-01)")

    # UnitPosition: the group members only, and nothing but the kind of the answer.
    if names_used(position[1], ("UnitPosition",)):
        problems.append(f"{name}: names UnitPosition outside the position section (SPEC-08 P20)")
    inside = code_only(position[0])
    if len(re.findall(r"UnitPosition", inside)) != 1 or POSITION_ASK not in inside:
        problems.append(f"{name}: UnitPosition must be asked once, about the checked member and the player "
                        "(SPEC-08 P20)")
    code = code_only(source)
    if IS_MEMBER not in code or len(re.findall(r"(?<![\w])isMember\s*=|function isMember(?![\w])", code)) != 1:
        problems.append(f"{name}: isMember() must accept the group's own tokens only (SPEC-08 P20)")
    if not POSITION_GUARD.search(inside) or re.search(r"(?<![\w])unit\s*=[^=]", inside):
        problems.append(f"{name}: the position question must start by refusing who is not a group member "
                        "(SPEC-08 P20, SPEC-11 GD-01)")
    for used in names_used(inside, GUID_SECTION_NEVER):
        problems.append(f"{name}: the position section names {used}: it never saves, logs, counts or prints "
                        "(SPEC-08 P20)")
    if re.search(r"(?<![\w])(?:x|y|maps?\[?\d?\]?)\s*[-+*/%^]|[-+*/%^]\s*(?:x|y|map)(?![\w])", inside) or \
            names_used(inside, ("math", "string", "tostring", "format")):
        problems.append(f"{name}: the position section works with a coordinate: only its kind is kept (SPEC-08 P20)")
    for line in re.findall(r"return [^\n]*", inside):
        if line.strip() not in POSITION_RETURNS:
            problems.append(f"{name}: the position section returns more than a kind: {line.strip()} (SPEC-08 P20)")
    for assigned in re.findall(r"^\s*([\w.\[\]]+(?:\s*,\s*[\w.\[\]]+)*)\s*=[^=]", inside, re.M):
        if assigned not in ("x, y", "same", "kinds[i]", "maps[i]"):
            problems.append(f"{name}: the position section keeps something in {assigned} (SPEC-08 P20)")


def without_census(source):
    """Checks_ThreatAPI.lua without the table of P1 that only looks the functions up."""
    return re.sub(r"^local CENSUS = \{\n.*?^\}\n", "", source, flags=re.S | re.M)


def self_test(problems):
    """The rules of P19 and P20 accept their files and refuse each way of breaking them (on a copy in memory)."""
    for name, check_file, make_cases in ((P19_FILE, check_p19, p19_cases), (P20_FILE, check_p20, p20_cases)):
        path = os.path.join(PROBE, name)
        if not os.path.isfile(path):
            continue  # check() reports it
        good = read(path)

        def run(source, check_one=check_file):
            found = []
            check_one(found, source)
            return found

        if run(good):
            continue  # check() reports them: the cases below would only repeat it
        for what, (source, expected) in make_cases(good).items():
            found = run(source)
            if source == good or not any(expected in p for p in found):
                problems.append(f"tools/check_probe.py: self-test: {what} in {name} was not refused as expected: "
                                f"{found}")
    if names_used(without_census('local CENSUS = {\n    "CheckInteractDistance",\n}\nlocal x\n'), RANGE_CALLS) or \
            not names_used(without_census('local CENSUS = {\n}\nf("CheckInteractDistance")\n'), RANGE_CALLS):
        problems.append("tools/check_probe.py: self-test: the census of P1 is not left out as expected")


def p19_cases(good):
    """What each broken copy of P19's file does -> (the copy, what the refusal must say)."""
    end = "-- note: end"
    return {
        "a position": (good + '\nCall(rawget(_G, "UnitPosition"), "target")\n', "names UnitPosition"),
        "a squared range": (good + '\nCall(rawget(_G, "UnitDistanceSquared"), "target")\n',
                            "names UnitDistanceSquared"),
        "a speed": (good + '\nCall(rawget(_G, "GetUnitSpeed"), "target")\n', "names GetUnitSpeed"),
        "a cast": (good + '\nCall(rawget(_G, "CastSpellByID"), 100)\n', "names CastSpellByID"),
        "the use of an item": (good + '\nCall(rawget(_G, "UseItemByName"), 835)\n', "names UseItemByName"),
        "a target": (good + '\nCall(rawget(_G, "TargetUnit"), "nameplate1")\n', "names TargetUnit"),
        "a raid marker": (good + '\nCall(rawget(_G, "SetRaidTarget"), "target", 1)\n', "names SetRaidTarget"),
        "a name": (good + '\nCall(rawget(_G, "UnitName"), "target")\n', "names UnitName"),
        "a saved distance": (good + '\nstore("p19").distance = 8\n', "names distance"),
        "a saved band": (good + '\nlocal lo, hi = 10, 20\n', "names lo"),
        "yards outside the note": (good + '\nstore("p19").yards = 8\n', "names yards outside"),
        "yards from the game": (good.replace(end, "Call(rawget(_G, 'X'))\n" + end), "the owner's note names Call"),
        "an unguarded item question": (good + '\nCall(API("C_Item", "IsItemInRange"), 835, "target")\n',
                                       "IsItemInRange outside the guarded question"),
        "an unguarded interaction": (good + '\nCall(rawget(_G, "CheckInteractDistance"), "target", 3)\n',
                                     "CheckInteractDistance outside the guarded question"),
        "a second question inside": (good.replace(ASKS_END, '-- x\nCall(API("C_Item", "IsItemInRange"), 1)\n' +
                                                  ASKS_END),
                                     "IsItemInRange must be named once"),
        "no combat check": (good.replace("if not calm() and not (inTrial and", "if not (inTrial and"),
                            "must be one function that starts with the combat check"),
        "a combat check that always passes": (good.replace('"InCombatLockdown"))) == "false"',
                                                           '"InCombatLockdown"))) ~= "true"'), "calm() must be"),
        "the trial's pass outside it": (good + '\naskGuarded("item", 835, "target", true)\n',
                                        "passes the combat check outside the trial"),
        "the trial's pass under another name": (good + "\nlocal ask = askGuarded\n", "askGuarded is only called"),
        "a trial started elsewhere": (good + "\ntrial = { ends = 1 }\n", "started once, in its own section"),
        "a trial the owner did not ask for": (good + "\nstartTrial()\n", "only /atwp run P19 combat"),
        "a lost section line": (good.replace(COMBAT_END, "-- the end"), "needs exactly one '-- combat: begin'"),
    }


def p20_cases(good):
    """What each broken copy of P20's file does -> (the copy, what the refusal must say)."""
    ask = 'Call(rawget(_G, "UnitPosition"), token)'
    plate = '\nmethod(plates[1], "%s")\n'

    def in_position(line):
        return good.replace(POSITION_END, line + "\n" + POSITION_END)
    cases = {
        "a plate measured with " + name: (good + plate % name, "names " + name)
        for name in ("GetCenter", "GetLeft", "GetScaledRect", "GetPoint", "Intersects", "IsMouseOver", "SetPoint",
                     "SetAlpha", "Hide")}
    cases.update({
        "a plate's rectangle": (good + plate % "GetRect", "names GetRect outside the group frames section"),
        "a plate among the group frames": (good.replace(FRAMES_END, 'readFrame({}, plates[1], {})\n' + FRAMES_END),
                                           "the group frames section names a nameplate"),
        "a rectangle kept": (good.replace('answer(method(frame, "GetRect"))', 'method(frame, "GetRect")'),
                             "straight into answer()"),
        "a squared range": (good + '\nCall(rawget(_G, "UnitDistanceSquared"), "party1")\n',
                            "names UnitDistanceSquared"),
        "a speed": (good + '\nCall(rawget(_G, "GetUnitSpeed"), "party1")\n', "names GetUnitSpeed"),
        "a cast": (good + '\nCall(rawget(_G, "CastSpellByID"), 100)\n', "names CastSpellByID"),
        "a target": (good + '\nCall(rawget(_G, "TargetUnit"), "party1")\n', "names TargetUnit"),
        "a name": (good + '\nCall(rawget(_G, "UnitName"), "party1")\n', "names UnitName"),
        "a saved distance": (good + '\nstore("p20").distance = 8\n', "names distance"),
        "a position elsewhere": (good + '\nCall(rawget(_G, "UnitPosition"), "party1")\n',
                                 "names UnitPosition outside the position section"),
        "the position of the target": (good.replace(ask, ask.replace("token", '"target"')),
                                       "asked once, about the checked"),
        "the position of a plate": (good.replace('ipairs({ unit, "player" }) do\n        local ok, x',
                                                 'ipairs({ unit, "nameplate1" }) do\n        local ok, x'),
                                    "asked once, about the checked"),
        "a second position": (in_position(ask.replace("token", '"player"')), "asked once, about the checked"),
        "no member check": (good.replace("    if not isMember(unit) then\n        return \"not a member\"",
                                         "    if not unit then\n        return \"not a member\""),
                            "must start by refusing who is not a group member"),
        "a wider member check": (good.replace('return unit == "player" or', 'return unit == "target" or'),
                                 "the group's own tokens only"),
        "a member check replaced": (good + "\nisMember = function() return true end\n",
                                    "the group's own tokens only"),
        "a unit changed after the check": (good.replace("    local kinds, maps = {}, {}\n",
                                                        '    unit = "target"\n    local kinds, maps = {}, {}\n'),
                                           "must start by refusing who is not a group member"),
        "a coordinate returned": (good.replace("return kinds[1], kinds[2], same", "return kinds[1], maps[1], same"),
                                  "returns more than a kind"),
        "a coordinate worked with": (good.replace('        return "readable"',
                                                  '        local d = x * x\n        return "readable"'),
                                     "works with a coordinate"),
        "a coordinate saved": (good.replace("        x, y = nil, nil",
                                            '        store("p20").x = x\n        x, y = nil, nil'),
                               "the position section names store"),
        "a coordinate kept outside": (good.replace("        x, y = nil, nil",
                                                   "        turn = x\n        x, y = nil, nil"),
                                      "keeps something in turn"),
        "an unguarded item question": (good + '\nCall(API("C_Item", "IsItemInRange"), 954, "party1")\n',
                                       "IsItemInRange outside the guarded question"),
        "an unguarded interaction": (good + '\nCall(rawget(_G, "CheckInteractDistance"), "party1", 3)\n',
                                     "CheckInteractDistance outside the guarded question"),
        "no combat check": (good.replace("if not calm() and not (inTrial and", "if not (inTrial and"),
                            "must be one function that starts with the combat check"),
        "the trial's pass outside it": (good + '\naskGuarded("item", 954, "party1", true)\n',
                                        "passes the combat check outside the trial"),
        "a trial the owner did not ask for": (good + "\nstartTrial()\n", "only /atwp run P20 combat"),
        "a note that asks the game": (good.replace(NOTE_END, "Call(rawget(_G, 'X'))\n" + NOTE_END),
                                      "the owner's note names Call"),
        "a lost section line": (good.replace(POSITION_END, "-- the end"), "needs exactly one '-- position: begin'"),
    })
    return cases


def check(problems, require=False):
    if not os.path.isdir(PROBE):
        problems.append("tools/probe/AzTw_Probe/ is missing")
        return
    lua_files = sorted(f for f in os.listdir(PROBE) if f.endswith(".lua"))

    toc = read(os.path.join(PROBE, "AzTw_Probe.toc")).splitlines()
    for line in ("## Interface: 16001", "## SavedVariables: AzTw_ProbeDB"):
        if line not in toc:
            problems.append(f"AzTw_Probe.toc: missing line '{line}'")
    listed = [line.strip() for line in toc if line.strip() and not line.startswith("#")]
    if sorted(listed) != lua_files:
        problems.append(f"AzTw_Probe.toc lists {sorted(listed)}, the folder has {lua_files}")

    if not re.search(r"^ignore:\n(?:[ \t]+-.*\n)*?[ \t]+- tools[ \t]*$", read(os.path.join(ROOT, ".pkgmeta")), re.M):
        problems.append(".pkgmeta: 'tools' is not in the ignore list (the probe must never be distributed)")

    for name in lua_files:
        source = read(os.path.join(PROBE, name))
        for used in names_used(source, SETTING_WRITERS):
            problems.append(f"{name}: names {used}: the probe never changes a CVar or a setting (PRB-04)")
        if name == P13_FILE:
            for used in names_used(source, P13_NEVER):
                problems.append(f"{name}: names {used}: P13 never asks a position or a distance (SPEC-07 PA-03)")
        if name == P14_FILE:
            check_p14(problems, source)
        else:
            for used in names_used(source, ("SetAlpha", "HookScript")):
                problems.append(f"{name}: names {used}: only the alpha trial of P14 ({P14_FILE}) writes a game frame")
        if name == P15_FILE:
            check_p15(problems, source)
        elif names_used(source, (DRAW_WRITE,)):
            problems.append(f"{name}: names {DRAW_WRITE}: only the swirl trial of P15 ({P15_FILE}) draws a cooldown")
        if name == P16_FILE:
            check_p16(problems, source)
        if name == P17_FILE:
            check_p17(problems, source)
        if name == P18_FILE:
            check_p18(problems, source)
        if name == P19_FILE:
            check_p19(problems, source)
        elif name == P20_FILE:
            check_p20(problems, source)
        else:
            for used in names_used(without_census(source), RANGE_CALLS):
                problems.append(f"{name}: names {used}: only P19 ({P19_FILE}) and P20 ({P20_FILE}) ask the items and "
                                "the interactions")
        if name != P20_FILE:
            for used in names_used(without_census(source), P20_ONLY):
                problems.append(f"{name}: names {used}: only P20 ({P20_FILE}) asks it (SPEC-08 P20)")
    self_test(problems)
    for needed, check_id in ((P13_FILE, "P13, M13.2"), (P14_FILE, "P14, M14.2"), (P15_FILE, "P15, M16.2"),
                             (P16_FILE, "P16, M17.2"), (P17_FILE, "P17, M18.2"),
                             (P18_FILE, "P18, M19.3"), (P19_FILE, "P19, M21.2"), (P20_FILE, "P20, M22.2")):
        if needed not in lua_files:
            problems.append(f"tools/probe/AzTw_Probe/{needed} is missing ({check_id})")

    compile_file = lupa_compiler() or luac_compiler()
    if compile_file is None:
        # Isolated mode (-I) hides the user's site-packages, where lupa may live: try once without it.
        if sys.flags.isolated:
            proc = subprocess.run([sys.executable, "-X", "utf8", os.path.abspath(__file__), "--require"],
                                  capture_output=True, text=True)
            if proc.returncode == 0:
                return
            if "no Lua 5.1 compiler" not in proc.stdout:
                problems.extend((proc.stdout + proc.stderr).strip().splitlines()[:-1])
                return
        if require:
            problems.append("probe syntax check: no Lua 5.1 compiler (pip install lupa)")
        else:
            print("probe syntax check skipped: no Lua 5.1 compiler (lupa or luac 5.1).")
        return
    for name in lua_files:
        error = compile_file(os.path.join(PROBE, name), "tools/probe/AzTw_Probe/" + name)
        if error:
            problems.append(f"Lua syntax: {error}")


def main(argv):
    problems = []
    check(problems, require="--require" in argv)
    problems = list(dict.fromkeys(problems))  # the isolated run may repeat what the second run found
    for p in problems:
        print(p)
    print(f"probe checked, {len(problems)} problem(s).")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

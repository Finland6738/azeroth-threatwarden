-- ThreatCalc: the numbers derived from the threat reads (SPEC-02 §2, SPEC-03 §2.2, §2.5, ADR 0003). Lua 5.1, no game
-- API, no state of its own: Data/ThreatModel.lua keeps the rows and calls these functions on every update.
-- Threatwarden's own.
--
--   Margin                calculated  a non tank: 100 - p, in points; nil when p is not known
--   TankMargin            calculated  the unit holding the mob: 100 - s, s the highest scaled % of the other rows read
--                                     in `values`; [probe P2]: UnitThreatPercentageOfLead only when USE_LEAD is true
--   Trend                 estimated   least-squares slope of the scaled % over the valid samples of the last 3 s
--                                     (N >= 3 over >= 0.5 s), points per second, with a confidence from N and R²;
--                                     Fit is that regression on its sums, TrendOf the same on a list of readings (M10.2)
--   Overtake              predicted   (100 - p) / trend for a non tank, only with trend > 0, confidence >= medium,
--                                     p < 100 and a result <= 10 s, rounded up to the second
--   PredictedWarning      predicted   (D - p) / trend <= 3 s with confidence >= medium (the predicted WARNING, M2.4)
--
-- Nothing here ever turns an unknown into a number: a nil in gives a nil out, with the reason it is missing
-- ("insufficient" = Insufficient data, "state-only", "alone", "not-rising", "low-confidence", "beyond", "holder", or the
-- reason of the read). The samples are a ring of SIZE pairs (observedAt, scaled %), made once per row (ARC-06).
--
-- Time-to-pull per mob (SPEC-07 §8.3, M11.2): the mobs of the rotation use the same regression with the rules of
-- ThreatCalc.MOB (a 5 s window, at least 5 samples over 2 s) on a ring of their own (NewMobRing: observedAt, scaled %
-- and d, the raw threat of the unit minus the holder's), restarted after a gap of max(2 * I, 1 s); MobFit sums p and d
-- in one pass. Without rules Fit and Trend are the monitor's: nothing changes for the monitor.
local ADDON_NAME, ns = ...
ns = ns or {}
ns.modules = ns.modules or {}

local ThreatCalc = {}
ns.ThreatCalc, ns.modules.ThreatCalc = ThreatCalc, ThreatCalc

local type, ceil = type, math.ceil

ThreatCalc.SIZE = 32          -- samples kept per row (SPEC-03 §2.5)
ThreatCalc.WINDOW = 3         -- seconds of samples the trend looks at
ThreatCalc.MIN_SAMPLES = 3    -- fewer valid samples: Insufficient data (M2.3 Done when)
ThreatCalc.MIN_SPAN = 0.5     -- seconds the samples of a trend must cover
ThreatCalc.GAP = 1            -- seconds between two valid samples that restart the ring
ThreatCalc.HIGH = { samples = 8, r2 = 0.8 }
ThreatCalc.MEDIUM = { samples = 5, r2 = 0.5 }
ThreatCalc.MAX_OVERTAKE = 10  -- seconds: a later overtake is not shown
ThreatCalc.ARROW = 2          -- points per second beyond which the trend arrow points up or down (SPEC-03 §2.5)
ThreatCalc.WARNING_AHEAD = 3  -- seconds: the predicted WARNING (SPEC-03 §2.2)
ThreatCalc.USE_LEAD = false   -- [probe P2]: true only if UnitThreatPercentageOfLead proves to be the % over the second
-- SPEC-07 §8.3, SPEC-09 Q41: the rules of a trend on a mob of the rotation (the one place).
ThreatCalc.MOB = { window = 5, minSamples = 5, minSpan = 2, size = 16 }
-- SPEC-07 §8.4: the rough trend that only chooses the hot mobs (never shown): 3 samples over 0.5 s in the same window.
ThreatCalc.ROUGH = { window = 5, minSamples = 3, minSpan = 0.5 }

local EPSILON = 1e-6
local RANK = { high = 3, medium = 2, low = 1, unknown = 0 }

-- True when `confidence` is at least medium.
function ThreatCalc.Trusted(confidence)
	return (RANK[confidence] or 0) >= RANK.medium
end

local function finite(v)
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

---------------------------------------------------------------------------------------------------------------------
-- The ring of samples
---------------------------------------------------------------------------------------------------------------------
-- A ring of SIZE samples, filled with zeros so that pushing into it never grows a table.
function ThreatCalc.NewSamples()
	local s = { t = {}, p = {}, head = 0, count = 0 }
	for i = 1, ThreatCalc.SIZE do s.t[i], s.p[i] = 0, 0 end
	return s
end

function ThreatCalc.Reset(s)
	s.head, s.count = 0, 0
end

-- The newest sample's time, or nil for an empty ring.
function ThreatCalc.Last(s)
	if s.count == 0 then return nil end
	return s.t[s.head]
end

-- Adds a valid sample. A sample not newer than the last one is ignored (a duplicate read, MON-07: an older sample never
-- replaces a newer one); a gap of more than GAP seconds since the last one restarts the ring (SPEC-03 §2.5).
-- Returns true when added.
function ThreatCalc.Push(s, t, p)
	if not finite(t) or not finite(p) then return false end
	if s.count > 0 then
		local last = s.t[s.head]
		if t <= last then return false end
		if t - last > ThreatCalc.GAP then s.head, s.count = 0, 0 end
	end
	local size = ThreatCalc.SIZE
	local head = s.head % size + 1
	s.t[head], s.p[head] = t, p
	s.head = head
	if s.count < size then s.count = s.count + 1 end
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- Trend (estimated)
---------------------------------------------------------------------------------------------------------------------
-- ThreatCalc.Trend(samples, now) -> slope (points per second) or nil, confidence, samples used, r2.
-- Least squares over the samples of the last WINDOW seconds before `now` (the newest sample when `now` is nil).
-- Fewer than MIN_SAMPLES samples, or less than MIN_SPAN seconds between the first and the last: nil, "unknown"
-- (Insufficient data). A constant series has slope 0 and counts as R² = 1.
-- `rules` (optional, ThreatCalc.MOB): window, minSamples, minSpan of a mob of the rotation; without, the monitor's.
function ThreatCalc.Trend(s, now, rules)
	local count = s.count
	if count == 0 then return nil, "unknown", 0, nil end
	local size, ts, ps, head = s.size or ThreatCalc.SIZE, s.t, s.p, s.head
	local newest = ts[head]
	if not finite(now) then now = newest end
	local from, to = now - (rules and rules.window or ThreatCalc.WINDOW) - EPSILON, now + EPSILON   -- a little slack for the float sums of times
	local n, sx, sy, sxx, sxy, syy = 0, 0, 0, 0, 0, 0
	local first, last = nil, nil
	local i = head
	for _ = 1, count do
		local t = ts[i]
		if t < from then break end   -- older from here on
		if t <= to then
			local x, y = t - newest, ps[i]   -- times relative to the newest sample: small numbers, stable sums
			n = n + 1
			sx, sy = sx + x, sy + y
			sxx, sxy, syy = sxx + x * x, sxy + x * y, syy + y * y
			if not last then last = t end
			first = t
		end
		i = i - 1
		if i < 1 then i = size end
	end
	return ThreatCalc.Fit(n, sx, sy, sxx, sxy, syy, n > 0 and last - first or 0, rules)
end

-- ThreatCalc.Fit(n, sx, sy, sxx, sxy, syy, span) -> slope or nil, confidence, n, r2: the least squares of the trend
-- from the sums of n samples (x in seconds, y in percent) covering `span` seconds, with the thresholds of SPEC-03 §2.5.
-- The one regression of the addon: Trend (the monitor) and TrendOf (Data/AggroLoss.lua, M10.2) both end here, and
-- MobFit (M11.2). `rules` (optional): minSamples and minSpan of ThreatCalc.MOB or ROUGH; without, the monitor's.
function ThreatCalc.Fit(n, sx, sy, sxx, sxy, syy, span, rules)
	local minSamples, minSpan = ThreatCalc.MIN_SAMPLES, ThreatCalc.MIN_SPAN
	if rules then minSamples, minSpan = rules.minSamples, rules.minSpan - EPSILON end   -- float dust of the clock
	if n < minSamples or span < minSpan then return nil, "unknown", n, nil end
	local varX = sxx - sx * sx / n
	if varX <= 0 then return nil, "unknown", n, nil end
	local covXY = sxy - sx * sy / n
	local varY = syy - sy * sy / n
	local slope = covXY / varX
	local r2
	if varY <= 1e-9 * n then
		r2 = 1
	else
		r2 = covXY * covXY / (varX * varY)
		if r2 > 1 then r2 = 1 elseif r2 < 0 then r2 = 0 end
	end
	local confidence = "low"
	if n >= ThreatCalc.HIGH.samples and r2 >= ThreatCalc.HIGH.r2 then
		confidence = "high"
	elseif n >= ThreatCalc.MEDIUM.samples and r2 >= ThreatCalc.MEDIUM.r2 then
		confidence = "medium"
	end
	return slope, confidence, n, r2
end

-- ThreatCalc.TrendOf(ts, ps, first, last) -> as Fit: the trend of the readings ts[first..last] (seconds, ascending)
-- and ps[first..last] (percent), all of them, with the times taken relative to the newest like Trend. For a list of
-- recorded readings (SPEC-05 §11.5), not for the ring of the monitor.
function ThreatCalc.TrendOf(ts, ps, first, last)
	if not first or not last or last < first then return nil, "unknown", 0, nil end
	local newest = ts[last]
	local n, sx, sy, sxx, sxy, syy = 0, 0, 0, 0, 0, 0
	for i = last, first, -1 do
		local x, y = ts[i] - newest, ps[i]
		n = n + 1
		sx, sy = sx + x, sy + y
		sxx, sxy, syy = sxx + x * x, sxy + x * y, syy + y * y
	end
	return ThreatCalc.Fit(n, sx, sy, sxx, sxy, syy, newest - ts[first])
end

---------------------------------------------------------------------------------------------------------------------
-- The ring of a followed unit of a mob (SPEC-07 §8.2, M11.2)
---------------------------------------------------------------------------------------------------------------------
-- A ring of MOB.size samples: t (observedAt), p (scaled %), d (raw threat of the unit minus the holder's) with hasD,
-- filled with zeros once (made with the slot, never in a tick). unitKey, holderKey and interval say which unit, on
-- which holder and at which expected interval it was filled last.
function ThreatCalc.NewMobRing()
	local size = ThreatCalc.MOB.size
	local r = { t = {}, p = {}, d = {}, hasD = {}, head = 0, count = 0, size = size,
		unitKey = false, holderKey = false, interval = 0, row = false }
	for i = 1, size do r.t[i], r.p[i], r.d[i], r.hasD[i] = 0, 0, 0, false end
	return r
end

-- Empties the ring; `unitKey` (optional) gives it to another unit (false: to none).
function ThreatCalc.ResetMobRing(r, unitKey)
	r.head, r.count = 0, 0
	r.holderKey, r.row = false, false
	if unitKey ~= nil then r.unitKey = unitKey end
end

-- The gap that restarts a mob's ring: max(2 * interval, 1 s), the freshness limit of the mob (SPEC-07 §1.5, §8.2).
function ThreatCalc.MobGap(interval)
	if finite(interval) and 2 * interval > 1 then return 2 * interval end
	return 1
end

-- Adds a sample to a mob's ring: t, p (finite), d (a number or nil: no raw threat), at the expected `interval` of the
-- read. A sample not newer than the last one is ignored; a gap over MobGap of the interval saved with the last sample
-- restarts the ring. Returns true when added.
function ThreatCalc.PushMob(r, t, p, d, interval)
	if not finite(t) or not finite(p) then return false end
	if r.count > 0 then
		local last = r.t[r.head]
		if t <= last then return false end
		if t - last > ThreatCalc.MobGap(r.interval) + 1e-9 then r.head, r.count = 0, 0 end
	end
	local size = r.size
	local head = r.head % size + 1
	r.t[head], r.p[head] = t, p
	if finite(d) then r.d[head], r.hasD[head] = d, true else r.d[head], r.hasD[head] = 0, false end
	r.head = head
	if r.count < size then r.count = r.count + 1 end
	r.interval = finite(interval) and interval or 0
	return true
end

-- ThreatCalc.MobFit(r, now, out) -> out: one pass over the samples of the last MOB.window seconds, the sums of p and of
-- d together (SPEC-07 §8.3, §8.6). Writes in `out` (the caller's, reused):
--   trend, confidence, n, span      the scaled % with the rules of MOB (estimated; nil: Insufficient data)
--   rough                            the slope with the rules of ROUGH (3 samples over 0.5 s), only to choose hot mobs
--   p                                the newest sample's scaled %, at                  its observedAt
--   net, netConfidence, netN, netSpan  the slope of d with the rules of MOB (raw threat per second, estimated)
function ThreatCalc.MobFit(r, now, out)
	out.trend, out.confidence, out.n, out.span, out.rough = nil, "unknown", 0, 0, nil
	out.p, out.at = nil, nil
	out.net, out.netConfidence, out.netN, out.netSpan = nil, "unknown", 0, 0
	local count = r.count
	if count == 0 then return out end
	local size, ts, ps, ds, hs, head = r.size, r.t, r.p, r.d, r.hasD, r.head
	local newest = ts[head]
	out.p, out.at = ps[head], newest
	if not finite(now) then now = newest end
	local from, to = now - ThreatCalc.MOB.window - EPSILON, now + EPSILON
	local n, sx, sy, sxx, sxy, syy = 0, 0, 0, 0, 0, 0
	local m, dx, dy, dxx, dxy, dyy = 0, 0, 0, 0, 0, 0
	local first, last, dFirst, dLast = nil, nil, nil, nil
	local i = head
	for _ = 1, count do
		local t = ts[i]
		if t < from then break end
		if t <= to then
			local x, y = t - newest, ps[i]
			n = n + 1
			sx, sy = sx + x, sy + y
			sxx, sxy, syy = sxx + x * x, sxy + x * y, syy + y * y
			if not last then last = t end
			first = t
			if hs[i] then
				local v = ds[i]
				m = m + 1
				dx, dy = dx + x, dy + v
				dxx, dxy, dyy = dxx + x * x, dxy + x * v, dyy + v * v
				if not dLast then dLast = t end
				dFirst = t
			end
		end
		i = i - 1
		if i < 1 then i = size end
	end
	local span = n > 0 and last - first or 0
	out.span = span
	-- the same sums once: a trend is also the rough slope (one window), and too few samples need no regression (M11.4)
	local MOB = ThreatCalc.MOB
	out.n = n
	if n >= MOB.minSamples then
		out.trend, out.confidence = ThreatCalc.Fit(n, sx, sy, sxx, sxy, syy, span, MOB)
	end
	if out.trend then
		out.rough = out.trend
	elseif n >= ThreatCalc.ROUGH.minSamples then
		out.rough = ThreatCalc.Fit(n, sx, sy, sxx, sxy, syy, span, ThreatCalc.ROUGH)
	end
	local dSpan = m > 0 and dLast - dFirst or 0
	out.netSpan = dSpan
	out.netN = m
	if m >= MOB.minSamples then
		out.net, out.netConfidence = ThreatCalc.Fit(m, dx, dy, dxx, dxy, dyy, dSpan, MOB)
	end
	return out
end

---------------------------------------------------------------------------------------------------------------------
-- Margin (calculated)
---------------------------------------------------------------------------------------------------------------------
-- The margin of a non tank: 100 - p points, or nil and "missing" when p is not known.
function ThreatCalc.Margin(p)
	if not finite(p) then return nil, "missing" end
	return 100 - p, nil
end

-- The margin of the unit holding the mob: 100 - s, with s the highest scaled % among the other rows read in `values`.
--   second   the highest scaled % of the others, or nil
--   others   how many other rows are on the threat list (present), read in any mode
--   reason   why `second` is nil while others exist (the reason of the first of them)
--   lead     the holder's UnitThreatPercentageOfLead, used only when USE_LEAD is true [probe P2]
-- Returns margin or nil, and the reason: "alone" (no one else on the list), or the reason of the others.
function ThreatCalc.TankMargin(second, others, reason, lead)
	if ThreatCalc.USE_LEAD and finite(lead) then return lead - 100, nil end
	if finite(second) then return 100 - second, nil end
	if not others or others == 0 then return nil, "alone" end
	return nil, reason or "missing"
end

---------------------------------------------------------------------------------------------------------------------
-- Predictions
---------------------------------------------------------------------------------------------------------------------
-- ThreatCalc.Overtake(p, trend, confidence) -> whole seconds (rounded up) until a non tank may take the aggro, or nil
-- and the reason: "insufficient" (no trend or no p), "not-rising" (trend <= 0), "low-confidence", "has-aggro"
-- (p >= 100), "beyond" (more than MAX_OVERTAKE seconds).
function ThreatCalc.Overtake(p, trend, confidence)
	if not finite(p) or not finite(trend) then return nil, "insufficient" end
	if p >= 100 then return nil, "has-aggro" end
	if trend <= EPSILON then return nil, "not-rising" end   -- a flat series gives a float dust slope
	if not ThreatCalc.Trusted(confidence) then return nil, "low-confidence" end
	local t = (100 - p) / trend
	if t > ThreatCalc.MAX_OVERTAKE then return nil, "beyond" end
	return ceil(t - 1e-9), nil
end

-- True when the trend says that p reaches the DANGER threshold `danger` within WARNING_AHEAD seconds with a confidence
-- of at least medium (SPEC-03 §2.2); the seconds as a second value.
function ThreatCalc.PredictedWarning(p, trend, confidence, danger)
	if not finite(p) or not finite(trend) or not finite(danger) then return false end
	if p >= danger or trend <= EPSILON or not ThreatCalc.Trusted(confidence) then return false end
	local t = (danger - p) / trend
	return t <= ThreatCalc.WARNING_AHEAD, t
end

-- True when a read observed at `observedAt`, expected every `interval` seconds (nil: no place in the round robin), is
-- older than the freshness threshold max(2 * interval, 0.5 s) at `now` (SPEC-03 §1.5, DAT-12).
function ThreatCalc.IsStale(observedAt, interval, now)
	if not finite(observedAt) or not finite(now) then return true end
	local limit = 0.5
	if finite(interval) and 2 * interval > limit then limit = 2 * interval end
	return now - observedAt > limit + 1e-9
end

if ns.addon then ns.addon.ThreatCalc = ThreatCalc end

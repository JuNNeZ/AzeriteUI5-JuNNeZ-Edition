local _, ns = ...
local oUF = ns.oUF
local Private = oUF.Private

function Private.argcheck(value, num, ...)
	assert(type(num) == 'number', "Bad argument #2 to 'argcheck' (number expected, got " .. type(num) .. ')')

	for i = 1, select('#', ...) do
		if(type(value) == select(i, ...)) then return end
	end

	local types = string.join(', ', ...)
	local name = debugstack(2,2,0):match(": in function [`<](.-)['>]")
	error(string.format("Bad argument #%d to '%s' (%s expected, got %s)", num, name, types, type(value)), 3)
end

function Private.print(...)
	print('|cff33ff99oUF:|r', ...)
end

function Private.nierror(...)
	return geterrorhandler()(...)
end

function Private.xpcall(func, ...)
	return xpcall(func, Private.nierror, ...)
end

function Private.unitExists(unit)
	return unit and (UnitExists(unit) or UnitIsVisible(unit))
end

-- AzeriteUI: UnitIsUnit is SecretWhenUnitComparisonRestricted on both clients. Whether two
-- tokens are the same unit, without ever testing a secret: the same token always is; other
-- tokens only when C_Secrets.CanCompareUnitTokens allows it and the answer is readable
-- (as oUF upstream's Private.unitIsUnit). Anything unreadable answers false.
function Private.unitIsUnit(unit1, unit2)
	if(unit1 == nil or unit2 == nil) then
		return false
	end
	if(issecretvalue and (issecretvalue(unit1) or issecretvalue(unit2))) then
		return false
	end
	if(unit1 == unit2) then
		return true
	end
	if(C_Secrets and C_Secrets.CanCompareUnitTokens) then
		local ok, canCompare = pcall(C_Secrets.CanCompareUnitTokens, unit1, unit2)
		if(not ok or (issecretvalue and issecretvalue(canCompare)) or not canCompare) then
			return false
		end
	end
	local ok, same = pcall(UnitIsUnit, unit1, unit2)
	if(not ok or (issecretvalue and issecretvalue(same))) then
		return false
	end
	return same and true or false
end

local validator = CreateFrame('Frame')

function Private.validateUnit(unit)
	local isOK, _ = pcall(validator.RegisterUnitEvent, validator, 'UNIT_HEALTH', unit)
	if(isOK) then
		_, unit = validator:IsEventRegistered('UNIT_HEALTH')
		validator:UnregisterEvent('UNIT_HEALTH')

		return not not unit
	end
end

function Private.validateEvent(event)
	if(C_EventUtils and C_EventUtils.IsEventValid) then
		return C_EventUtils.IsEventValid(event)
	end
	local isOK = xpcall(validator.RegisterEvent, Private.nierror, validator, event)
	if(isOK) then
		validator:UnregisterEvent(event)
	end

	return isOK
end

function Private.isUnitEvent(event, unit)
	local isOK = pcall(validator.RegisterUnitEvent, validator, event, unit)
	if(isOK) then
		validator:UnregisterEvent(event)
	end

	return isOK
end

local validSelectionTypes = {}
for _, selectionType in next, oUF.Enum.SelectionType do
	validSelectionTypes[selectionType] = selectionType
end

function Private.unitSelectionType(unit, considerHostile)
	if(considerHostile and UnitThreatSituation('player', unit)) then
		return 0
	else
		return validSelectionTypes[UnitSelectionType(unit, true)]
	end
end

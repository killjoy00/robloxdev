--!strict
-- Small rules for starting battles and the first visit, shared by the server and client
-- and kept pure so tests can run them.
local F = {}
type Entry = {match: any, busy: boolean?, saving: boolean?, p: any}
type Snapshot = {first: boolean?, daily: {day: number}?}
-- Whether a player's server entry can start a battle now. The server marks the entry busy
-- before it saves, so a second tap on a look (or the portal) is refused here.
function F.canBegin(e: Entry): boolean
	return not e.match and not e.busy and not e.saving and e.p ~= nil
end
-- The daily reward card waits until her first battle has begun, so it never sits between
-- a new player and the castle. `shown` is the day already shown this session.
function F.showDaily(data: Snapshot, shown: number?): boolean
	return data.daily ~= nil and not data.first and data.daily.day ~= shown
end
return F

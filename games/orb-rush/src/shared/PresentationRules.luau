-- Pure presentation policy: no changes to scoring, speed, duration or collision.
local P={}
function P.smoothAlpha(dt,rate) return 1-math.exp(-math.clamp(dt,0,.25)*rate) end
function P.cameraFov(base,speed,portrait,dash,anticipate,enabled)
    local normal=math.clamp(base+(portrait and 5 or 0),55,88)
    if not enabled then return base end
    local speedBoost=math.clamp((speed-17)/35,0,1)*5
    return math.clamp(normal+math.max(speedBoost,dash and 7 or 0,anticipate and 2 or 0),55,95)
end
function P.effectBudget(touch,low,motion)
    return {hz=low and 15 or (touch and 20 or 30),avatarDistance=low and 48 or (touch and 72 or 105),
        orbDistance=low and 38 or (touch and 55 or 75),particles=not motion and .30 or (low and .45 or (touch and .65 or 1)),
        auraCount=not motion and 0 or (low and 2 or 4)}
end
function P.shotDuration(kind,remaining)
    return math.max(0,math.min(kind=="intro" and 1.45 or 2.15,remaining-(kind=="intro" and .45 or .25)))
end
function P.musicMix(phase,playing,seconds,enabled)
    if not enabled then return 0,0,0 end
    if playing then return 0,1,math.clamp((30-seconds)/20,0,1) end
    if phase=="COUNTDOWN" then return .10,.45,0 end
    if phase=="RESULTS" then return .48,0,0 end
    return .75,0,0
end
return P

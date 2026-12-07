-- Pure, deterministic instructional action cycle.
local D={}
function D.sample(step,elapsed,motion)
    local t=motion and math.max(0,elapsed)%3.2 or 1.65
    if step==0 then
        return {progress=math.clamp(t/1.4,0,1),carry=t>=1.4,stride=t<1.4 and t*10 or 0,lean=0,transfer=0}
    elseif step==1 then
        return {progress=math.clamp(t/1.25,0,1),carry=t<1.25,stride=t<1.25 and t*10 or 0,lean=0,transfer=math.clamp((t-1.25)/.8,0,1)}
    else
        local run=math.clamp((t-.7)/.5,0,1)
        return {progress=run,carry=false,stride=run>0 and run<1 and t*18 or 0,lean=math.sin(run*math.pi)*.32,transfer=0}
    end
end
return D

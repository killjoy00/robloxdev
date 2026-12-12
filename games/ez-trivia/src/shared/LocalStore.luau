-- Studio-only session storage. No network calls or cross-session state.
local L={}
local function copy(v)
    if type(v)~="table" then return v end
    local out={}
    for k,x in pairs(v) do out[k]=copy(x) end
    return out
end
function L.new()
    local stores={}
    local function get(kind,name,scope)
        local key=kind..":"..name..":"..(scope or "global")
        if stores[key] then return stores[key] end
        local rows={}
        local store={}
        function store:GetAsync(id) return copy(rows[id]) end
        function store:UpdateAsync(id,transform)
            local value=transform(copy(rows[id]))
            if value==nil then return nil end
            rows[id]=copy(value)
            return copy(value)
        end
        function store:GetSortedAsync(ascending,limit)
            assert(kind=="ordered")
            local result={}
            for id,value in pairs(rows) do table.insert(result,{key=id,value=value}) end
            table.sort(result,function(a,b)
                if a.value==b.value then return a.key<b.key end
                if ascending then return a.value<b.value end
                return a.value>b.value
            end)
            while #result>limit do table.remove(result) end
            return {GetCurrentPage=function() return copy(result) end}
        end
        stores[key]=store
        return store
    end
    return {
        GetDataStore=function(_,name,scope) return get("normal",name,scope) end,
        GetOrderedDataStore=function(_,name,scope) return get("ordered",name,scope) end,
    }
end
return L

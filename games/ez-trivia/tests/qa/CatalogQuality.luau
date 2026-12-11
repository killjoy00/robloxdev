-- Review leads only. No edits, no answer-key changes, no semantic truth claims.
return function(groups,emitLine)
    local function log(...) if emitLine then emitLine(...) else print(...) end end
    -- Punctuation can be the entire distinction between answer options (e.g.
    -- hashtag symbols, operator signs). Strip it only for prompt similarity.
    local function optionKey(s) return (string.lower(s):gsub("%s+"," "):gsub("^ ",""):gsub(" $","")) end
    local function norm(s) return optionKey((s:gsub("[%p%c]"," "))) end
    local function words(s)
        local set,n={},0
        for w in string.gmatch(s,"%S+") do if not set[w] then set[w]=true;n+=1 end end
        return set,n
    end
    local rows,byPrompt,byAnswer={}, {}, {}
    local flags={duplicateOptions=0,exactPrompt=0,conflictingKey=0,nearPrompt=0}
    local visual=0
    for _,group in ipairs(groups) do for _,q in ipairs(group.questions) do
        local row={id=q[1],group=group.name,prompt=q[3],key=optionKey(q[4][q[5]])}
        table.insert(rows,row)
        local opts={}
        for _,a in ipairs(q[4]) do
            local k=optionKey(a)
            if opts[k] then flags.duplicateOptions+=1;log("EZ_CATALOG_REVIEW duplicate-option",row.id,a) end
            opts[k]=true
        end
        if q[7] then visual+=1;continue end
        local p=norm(q[3])
        row.normal=p;row.words,row.n=words(p)
        byPrompt[p]=byPrompt[p] or {};table.insert(byPrompt[p],row)
        byAnswer[row.key]=byAnswer[row.key] or {};table.insert(byAnswer[row.key],row)
    end end
    local exact,conflicts,near={},{},{}
    for _,g in pairs(byPrompt) do if #g>1 then
        table.sort(g,function(a,b) return a.id<b.id end)
        for i=2,#g do
            flags.exactPrompt+=1;table.insert(exact,{g[1],g[i]})
            if g[1].key~=g[i].key then flags.conflictingKey+=1;table.insert(conflicts,{g[1],g[i]}) end
        end
    end end
    for _,g in pairs(byAnswer) do
        for i=1,#g do for j=i+1,#g do
            local a,b=g[i],g[j]
            if a.normal~=b.normal and a.n>=5 and b.n>=5 then
                local common=0;for w in pairs(a.words) do if b.words[w] then common+=1 end end
                if common/(a.n+b.n-common)>=.78 then
                    flags.nearPrompt+=1
                    if b.id<a.id then a,b=b,a end
                    table.insert(near,{a,b})
                end
            end
        end end
    end
    local function emit(label,items)
        table.sort(items,function(a,b) return a[1].id..":"..a[2].id<b[1].id..":"..b[2].id end)
        for _,pair in ipairs(items) do
            log("EZ_CATALOG_REVIEW",label,pair[1].id,pair[2].id,pair[1].prompt,pair[2].prompt,pair[1].key,pair[2].key)
        end
    end
    emit("exact-prompt",exact);emit("conflicting-key",conflicts);emit("near-prompt",near)
    log("EZ_CATALOG_QUALITY",#rows,visual,flags.duplicateOptions,flags.exactPrompt,flags.conflictingKey,flags.nearPrompt)
    return #rows,flags
end

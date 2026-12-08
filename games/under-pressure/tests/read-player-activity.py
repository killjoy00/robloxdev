import os,json,urllib.request,urllib.error,urllib.parse,datetime,collections
U="10780662763"
KEY=os.environ.get("ROBLOX_API_KEY","")
BASE="https://apis.roblox.com"
def call(url,payload=None,auth=False):
    h={"Accept":"application/json","User-Agent":"DeepTrouble-Owner-ReadOnly-Audit/1"}
    if auth:
        if not KEY:return "missing_key",{}
        assert url.startswith(BASE+"/")
        h["x-api-key"]=KEY
    if payload is not None:h["Content-Type"]="application/json"
    req=urllib.request.Request(url,headers=h,data=json.dumps(payload).encode() if payload is not None else None)
    try:
        with urllib.request.urlopen(req,timeout=15) as f:return f.status,json.loads(f.read(8000000))
    except urllib.error.HTTPError as e:return e.code,{}
    except Exception as e:return type(e).__name__,{}
def posid(x):
    if isinstance(x,dict): x=x.get("id") or x.get("userId")
    if isinstance(x,(str,int)) and str(x).isdigit() and int(x)>0:return str(x)
    return None
out={"checked_at":datetime.datetime.now(datetime.timezone.utc).isoformat(),"universe":U,"read_only":True}
status,d=call("https://games.roblox.com/v1/games?universeIds="+U)
out["public_game"]={"http":status}
owner=None
if status==200 and isinstance(d,dict) and d.get("data"):
    g=d["data"][0]
    if str(g.get("id"))==U:
        c=g.get("creator",{})
        if c.get("type")=="User":owner=posid(c.get("id"))
        out["public_game"].update({k:g.get(k) for k in ("visits","playing","created","updated","name")})
        out["public_game"]["creator_type"]=c.get("type")
out["creator_exclusion_available"]=owner is not None
now=datetime.datetime.now(datetime.timezone.utc)
start=now-datetime.timedelta(days=30)
def z(t):return t.isoformat(timespec="seconds").replace("+00:00","Z")
def sessions(step=None):
    q={"startTime":z(start),"endTime":z(now)}
    if step is not None:q.update({"funnelName":"onboarding","largestStep":step})
    rows=[];seen=set();unknown=0;complete=False;cursor=None
    for _ in range(20):
        if cursor:q["pageToken"]=cursor
        st,d=call(BASE+"/universe-session-metadata-service/v1/universes/"+U+"/play-sessions/query",q,True)
        if st!=200 or not isinstance(d,dict) or not isinstance(d.get("playSessions"),list):
            return {"http":st,"complete":False,"sessions_observed":len(rows)}
        for r in d["playSessions"]:
            if not isinstance(r,dict):continue
            sid=r.get("playSessionId") or r.get("sessionId")
            if sid:
                if sid in seen:continue
                seen.add(sid)
            rows.append(r)
        cursor=d.get("nextPageToken") or d.get("nextCursor")
        if not cursor:
            complete=not bool(d.get("hasMore") or d.get("nextPageCursor"))
            break
    users=set();nonowner=0;owner_sessions=0;unknown=0
    for r in rows:
        uid=posid(r.get("userId") or r.get("playerId") or r.get("user") or r.get("player"))
        if uid is None:unknown+=1;continue
        users.add(uid)
        if owner and uid==owner:owner_sessions+=1
        elif owner:nonowner+=1
    # Discover field paths without printing any individual player's raw values.
    fields=collections.defaultdict(list)
    def walk(obj,prefix=""):
        if isinstance(obj,dict):
            for key,v in obj.items():
                if isinstance(key,str) and key.replace("_","").isalnum() and len(key)<64:
                    walk(v,prefix+"."+key if prefix else key)
        elif isinstance(obj,list):
            for v in obj:walk(v,prefix+"[]")
        elif obj is not None:fields[prefix].append(obj)
    for row in rows:walk(row)
    shape={p:{"types":sorted({type(v).__name__ for v in values}),"present":len(values)} for p,values in fields.items()}
    candidates={}
    for p,vs in fields.items():
        tail=p.lower().split(".")[-1].replace("_","")
        if tail in ("userid","playerid","accountid","robloxuserid","robloxplayerid","useridentifier","playeruserid") or tail=="id" and any(n in p.lower().split(".")[:-1] for n in ("user","player","account")):
            distinct={str(v) for v in vs if isinstance(v,(int,str)) and not isinstance(v,bool)}
            candidates[p]={"distinct":len(distinct),"creator_matches":sum(str(v)==owner for v in vs) if owner else None,"rows_with_values":len(vs),"numeric_ids":sum(posid(v) is not None for v in vs)}
    breakdown={}
    for p,vs in fields.items():
        tail=p.lower().split(".")[-1].replace("_","")
        if tail in ("platform","exitreason","isstudiosession","isstudio","placerevision","placeversion","placeversionnumber","isprivate","isreservedserver","environment","servertype","sessiontype"):
            # Only safe enumerations, bool or numeric version values.
            safe=[str(v) for v in vs if isinstance(v,(int,bool)) or isinstance(v,str) and v in ("Phone","Tablet","Desktop","Console","VR","Windows","Mac","Android","iOS","Crashed","Left","Teleported","Disconnected","Unknown","Studio","Live","Public","Private","Reserved","Client","Playtest")]
            if safe:breakdown[p]=dict(collections.Counter(safe))
    result={"http":200,"complete":complete,"sessions_observed":len(rows),"distinct_known_accounts":len(users),"sessions_without_account_id":unknown,"identity_candidates":candidates}
    if step is None:
        allowed_events={"HarborVisit","SubmarineBoarded","DepartureReady","ExpeditionArrival","ExpeditionStarted","FirstChoiceAccepted","ExpeditionAbandoned","GuidedLessonStarted","GuidedLessonSelfReportedComplete","GuidedLessonSkipped","ExpeditionRematch","ExpeditionCompleted","SixDivesCompleted"}
        allowed_steps={"Harbor entered","Boarded submarine","Expedition joined","First accepted choice","Six dives completed"}
        groups=collections.defaultdict(list);unlinked=[]
        for row in rows:
            fid=row.get("firstPlaySessionId")
            if isinstance(fid,str) and fid:groups[fid].append(row)
            else:unlinked.append(row)
        def summary(rs):
            events=collections.Counter(e for row in rs for e in (row.get("customEventNames") or []) if e in allowed_events)
            progress=collections.Counter(str(f.get("stepName")) for row in rs for f in (row.get("funnelProgresses") or []) if isinstance(f,dict) and f.get("stepName") in allowed_steps)
            return {"sessions":len(rs),"versions":sorted({row["placeVersion"] for row in rs if isinstance(row.get("placeVersion"),int)}),"duration_seconds":round(sum(row.get("durationMilliseconds",0) for row in rs if isinstance(row.get("durationMilliseconds"),(int,float)))/1000,1),"known_event_sessions":dict(events),"known_funnel_steps":dict(progress)}
        result.update({"response_shape":shape,"safe_breakdown":breakdown,"distinct_first_session_identifiers":len(groups),"first_session_group_sizes":sorted(len(g) for g in groups.values()),"anonymous_group_summaries":sorted((summary(g) for g in groups.values()),key=lambda x:(x["sessions"],x["versions"],x["duration_seconds"])),"unlinked_sessions":len(unlinked),"all_sessions_summary":summary(rows)})
    if owner:
        result.update({"creator_sessions":owner_sessions,"other_account_sessions":nonowner,"distinct_other_accounts":len(users-{owner})})
    return result
out["session_window"]={"start":z(start),"end":z(now)}
out["sessions"]=sessions()
if out["sessions"]["http"]==200:
    out["onboarding"]={str(i):sessions(i) for i in range(1,6)}
# Saved profiles only: a join without a saved change may not create an entry.
path=BASE+"/datastores/v1/universes/"+U+"/standard-datastores/datastore/entries"
q={"datastoreName":"UnderPressureProfiles_v1","scope":"global","prefix":"player:","limit":100}
ids=set();complete=False;st=None
for _ in range(10):
    st,d=call(path+"?"+urllib.parse.urlencode(q),auth=True)
    if st!=200 or not isinstance(d,dict) or not isinstance(d.get("keys"),list):break
    for entry in d["keys"]:
        k=entry.get("key","")
        if isinstance(k,str) and k.startswith("player:") and posid(k[7:]):ids.add(k[7:])
    cursor=d.get("nextPageCursor")
    if not cursor:complete=True;break
    q["cursor"]=cursor
p={"list_http":st,"listing_complete":complete,"saved_accounts_observed":len(ids)}
if owner:p["saved_noncreator_accounts"]=len(ids-{owner})
# Only inspect small aggregated career counters; never output profile contents.
counts=collections.Counter();status_counts=collections.Counter()
for uid in sorted(ids)[:100]:
    st,d=call(path+"/entry?"+urllib.parse.urlencode({"datastoreName":"UnderPressureProfiles_v1","scope":"global","entryKey":"player:"+uid}),auth=True)
    status_counts[str(st)]+=1
    if st!=200 or not isinstance(d,dict):continue
    stats=d.get("lifetime")
    if not isinstance(stats,dict):continue
    counts["valid_career_profiles"]+=1
    if owner is not None and uid==owner:continue
    prefix="other_" if owner else "all_"
    for k in ("matches","practice","online","dives"):
        v=stats.get(k)
        if isinstance(v,(int,float)) and not isinstance(v,bool) and v>=0:counts[prefix+k]+=int(v)
    if isinstance(stats.get("matches"),(int,float)) and stats["matches"]>0:counts[prefix+"accounts_with_saved_matches"]+=1
p["profile_read_http_counts"]=dict(status_counts);p["counters"]=dict(counts)
p["profile_reads_complete"]=complete and len(ids)<=100 and status_counts.get("200",0)==len(ids)
out["saved_profiles"]=p
print("DEEP_TROUBLE_ACTIVITY "+json.dumps(out,sort_keys=True))
with open("deep-trouble-player-activity.json","w") as f:json.dump(out,f,indent=2)

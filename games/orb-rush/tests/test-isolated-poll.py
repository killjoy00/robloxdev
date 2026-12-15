#!/usr/bin/env python3
"""Deterministic no-network coverage of isolated task polling."""
from pathlib import Path
import json
import os
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
TASK = "universes/10780662936/places/130425295935465/versions/30/luau-execution-sessions/test/tasks/test"
MARKER = "ORB_PLACEMENT_STRESS_PASS"
COMPLETE = {"state": "COMPLETE", "error": None, "output": {"results": [MARKER]}}
PENDING = {"state": "PROCESSING", "error": None, "output": None}

# This fake curl handles only the fixed read endpoint. No live credentials,
# network, task creation or game APIs are used by these tests.
CURL = r'''#!/usr/bin/env python3
import json, os, pathlib, sys
args=sys.argv[1:]
assert not any(x in args for x in ("-X","--data-binary"))
assert any(x.startswith("https://apis.roblox.com/cloud/v2/") and x.endswith("?view=FULL") for x in args)
f=pathlib.Path(os.environ["FAKE_RESPONSES"])
a=json.loads(f.read_text())
assert a, "unexpected extra poll"
r=a.pop(0); f.write_text(json.dumps(a))
pathlib.Path(args[args.index("-D")+1]).write_text(r.get("headers",""))
pathlib.Path(args[args.index("-o")+1]).write_text(json.dumps(r.get("body",{})))
print(r.get("code","000"),end="")
sys.exit(r.get("exit",0))
'''
def run(responses, success, expected):
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp); fake=p/"curl"; fake.write_text(CURL); fake.chmod(0o755)
        sleep=p/"sleep"; sleep.write_text("#!/bin/sh\nexit 0\n"); sleep.chmod(0o755)
        f=p/"responses.json"; f.write_text(json.dumps(responses))
        env={**os.environ,"PATH":str(p)+os.pathsep+os.environ["PATH"],
             "FAKE_RESPONSES":str(f),"ROBLOX_API_KEY":"fixture-only"}
        result=subprocess.run(["bash",str(ROOT/"poll-isolated-task.sh"),TASK,str(p/"result"),MARKER],
                              env=env,text=True,capture_output=True,timeout=20)
        log=result.stdout+result.stderr
        assert (result.returncode==0)==success, log
        assert expected in log, log
        assert json.loads(f.read_text())==[], "unexpected remaining responses"

def response(body,code="200"):
    return {"code":code,"body":body}

run([response(PENDING),response(COMPLETE)],True,MARKER)
run([{"exit":35},{"code":"500"},{"code":"429","headers":"Retry-After: 7\r\n"},
     response(PENDING),response(COMPLETE)],True,"ORB_ENGINE_POLL_RETRY 429")
run([response({"state":"FAILED","error":"assertion","output":None})],False,"assertion")
run([response({"state":"COMPLETE","error":None,"output":{"results":["WRONG",MARKER]}})],False,"WRONG")
run([{"code":"403"}],False,"poll HTTP 403")
run([response({"state":"UNRECOGNIZED"})],False,"unexpected state")
run([response({"error":"invalid"})],False,"invalid task response")
print("ORB_ISOLATED_POLL_TEST_PASS")

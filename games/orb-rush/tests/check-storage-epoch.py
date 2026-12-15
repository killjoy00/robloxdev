#!/usr/bin/env python3
"""Static release guard: no previous-era store or numeric-best migration."""
import json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
registry=json.loads((root.parent.parent/"games.json").read_text())
game=next(g for g in registry["games"] if g["id"]=="orb-rush")
epoch=(root/"src/shared/StorageEpoch.luau").read_text()
assert f'S.profileNamespace="{game["save_namespace"]}"' in epoch
assert game["save_namespace"]=="OrbRushHotBankProfiles_v1"
assert 'S.soloNamespace="OrbRushHotBankSoloBest_v1"' in epoch
server=(root/"src/server")
for path in server.rglob("*.luau"):
    source=path.read_text()
    for forbidden in ("OrbRushProfiles_v1","OrbRushSoloBest_v1","Profile.withLegacy","legacyBest",'read("p:"'):
        assert forbidden not in source,(path,forbidden)
assert "GetDataStore(StorageEpoch.profileNamespace)" in (server/"Main.server.luau").read_text()
assert "GetOrderedDataStore(StorageEpoch.soloNamespace,StorageEpoch.soloScope(kind,week))" in (server/"Leaderboards.luau").read_text()
assert "StorageEpoch.careerKey" in (server/"Main.server.luau").read_text()
assert "StorageEpoch.careerKey" in (server/"CareerStore.luau").read_text()
print("ORB_STORAGE_EPOCH_SOURCE_PASS")

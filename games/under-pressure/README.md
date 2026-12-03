# Under Pressure — Roblox edition

Independent Roblox project; standalone iOS/Android/web edition and canonical design: [killjoy00/underpressure](https://github.com/killjoy00/underpressure/blob/main/DESIGN.md).

Prototype: 3–100 crew rules, secret simultaneous Stay/Escape decisions, 6.5-second server-controlled windows, continuously increasing depth display, six dives, solo continuation with zero on implosion, practice bots, a detailed modular 3D pressure chamber with gauges, manifolds, numbered bays and panoramic portholes; four depth-dependent ocean scenes (kelp/fish, wreck, jellies, abyssal life); animated practice diver models, public status badges, optional cinematic cabin camera, pressure-wave/debris effects, and a polished mobile HUD. Actual server capacity must be configured and load-tested. The effects toggle reduces motion and particles; actual Roblox device rendering and multiplayer Studio playtests still need verification. No Roblox place has been registered; auto-publication is disabled. No credentials or data from another game are used.

Run the workspace's existing Luau compiler and Rojo build pipeline. In Studio, start a local server or use the host's Add 7 Bots button and Start. Public matchmaking across separate servers, spectator reactions, authored character cosmetics, audio, and published experience setup are future work. DataStore namespace reserved for later cosmetics; this version does not persist profiles.

Publication requires a separate Roblox experience, a scoped Open Cloud key and the UNDER_PRESSURE_ROBLOX_UNIVERSE_ID / UNDER_PRESSURE_ROBLOX_PLACE_ID variables. Never point these at Star/Run or Orb Rush.

## Approved animal cabin

The standalone-style seated cabin is the primary Roblox view. Default Roblox avatars do not spawn in this edition: each actual active player or actual practice bot is represented by one original animal rig (otter, axolotl, cat, frog, penguin, rabbit, pufferfish, crab). The seating grid adapts to all active IDs (including 100), and resolved escapes remove the corresponding character. No generic crowd or duplicate human avatars. A 12-player room has three rows of four. The camera is deliberately fixed on the seated stage; character movement is cosmetic, not a gameplay mechanic. Species and seat layout are deterministic and separately tested. Matte pastel styling and the plain wordmark replace the industrial art. Real-device and Studio playtesting remains necessary.

# Under Pressure — Roblox edition

Independent Roblox project; standalone iOS/Android/web edition and canonical design: [killjoy00/underpressure](https://github.com/killjoy00/underpressure/blob/main/DESIGN.md).

Prototype: 3–100 crew rules, secret simultaneous Stay/Escape decisions, 6.5-second server-controlled windows, continuously increasing depth display, six dives, solo continuation with zero on implosion, practice bots, a basic 3D submarine interior and mobile-friendly Roblox HUD. Actual server capacity must be configured and load-tested. No Roblox place has been registered; auto-publication is disabled. No credentials or data from another game are used.

Run the workspace's existing Luau compiler and Rojo build pipeline. In Studio, start a local server or use the host's Add 7 Bots button and Start. Public matchmaking across separate servers, spectator reactions, detailed 3D art, audio, escape pod/implosion animations, and published experience setup are future work. DataStore namespace reserved for later cosmetics; this version does not persist profiles.

Publication requires a separate Roblox experience, a scoped Open Cloud key and the UNDER_PRESSURE_ROBLOX_UNIVERSE_ID / UNDER_PRESSURE_ROBLOX_PLACE_ID variables. Never point these at Star/Run or Orb Rush.

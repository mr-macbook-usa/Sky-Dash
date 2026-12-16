# Changelog

## Unreleased

### 🎮 Handheld version
- New offline version for the **Anbernic RG35XX Pro** and other PortMaster handhelds, in `handheld/`. It's written for the LÖVE 11.5 engine.
- Same runs, sky layers, monsters, power-ups, all 117 skins, the shop, trophies, stats and the Daily Challenge (the same course as the web version each day).
- Button controls and menus for the handheld; progress saved on the device. No online accounts or leaderboards.
- `handheld/SkyDash.zip` is ready to copy to the SD card. `handheld/build.sh` rebuilds it.

## v1.1.0

### 👤 Players, log in and sign out
- **Who's playing?** screen from the new **Switch player / Sign out** button at the top of the menu.
- **Create players** with their own **handle** (shown on the leaderboards) and an optional **PIN**. Each player has separate coins, skins, records, trophies and leaderboard entry.
- **🔑 Log in with handle & PIN**, or tap your player in the list. Five wrong tries locks logging in for 30 seconds.
- **🚪 Sign out**: nobody can play until a player is picked.
- **✏️ Edit**: change your handle, set/change/remove your PIN, or delete a player.
- Existing progress becomes **Player 1**. PINs are stored only as salted hashes.

### ☁️ Cloud save status
- A badge next to your name shows **☁️ Cloud saved**, **📱 This device only**, or **⚠️ Saved on this device**.

### 🔥 Real accounts on the web version (Firebase)
- Outside claude.ai the game can use Firebase for **Create account / Log in / Sign out / Change password** with a handle and password, from any device.
- Saves and leaderboards go to Cloud Firestore; [`firestore.rules`](https://github.com/mr-macbook-usa/Sky-Dash/blob/v1.1.0/firestore.rules) keeps each player's save private and their leaderboard entry their own.
- **Not switched on yet:** `FIREBASE_CONFIG` in `index.html` is still empty until a Firebase project is connected. Until then the web version saves on the device (guest mode). Setup steps are in the README.

### Notes
- The claude.ai version keeps using your claude.ai sign-in plus player PINs. Its accounts are separate from Firebase accounts.
- The PIN is a light lock for people sharing a device, not strong security.

**Full changes:** https://github.com/mr-macbook-usa/Sky-Dash/compare/v1.0.0...v1.1.0

## v1.0.0

First release: the endless sky platformer with real atmosphere layers, low-gravity space, monsters, power-ups (including the ULTRA RARE jetpack), a skin shop with 117 skins, account saves, a Daily Challenge, 7 leaderboards, rank tiers, rivals, trophies and stats.

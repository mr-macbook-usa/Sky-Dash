# Sky Dash for handhelds (PortMaster)

The handheld version of Sky Dash. It's written for the [LÖVE](https://love2d.org) 11.5 engine and packaged as a [PortMaster](https://portmaster.games) port. It was made for the **Anbernic RG35XX Pro** on the stock Anbernic OS. It should also run on other PortMaster devices with an aarch64 (64-bit ARM) chip.

Tested on a real RG35XX Pro running muOS 2606 Andromeda: it runs smoothly with the button controls below.

It is an **offline** version of the web game. It has the same runs, sky layers, monsters, power-ups (including the ULTRA RARE jetpack), all 117 skins, the shop, trophies, stats and the Daily Challenge. The Daily Challenge uses the same course as the web version each day. Progress is saved on the device. It has no online accounts or leaderboards.

## Install on an RG35XX Pro (stock Anbernic OS)

You need a USB micro SD card reader for your computer.

1. **Install PortMaster** if you don't have it yet. Follow the *Anbernic Stock OS* steps at <https://portmaster.games/installation.html>.
2. **Get the LÖVE runtime.** Connect the handheld to Wi-Fi, open **PortMaster**, go to **Options → Runtime Manager** and download **love_11.5**.
3. **Download `SkyDash.zip`** from this folder on GitHub: open the file, then press the download button.
4. **Unzip it** on your computer. You get a `Sky Dash.sh` file and a `skydash` folder.
5. **Copy both** into the `ports` folder on the micro SD card that holds your games. That's the folder where PortMaster keeps its ports, such as `Roms/PORTS`.
6. Put the card back in, turn the handheld on and start **Sky Dash** from the **Ports** list.

If it doesn't start, look in `skydash/log.txt` on the SD card for the error.

## Install on muOS

muOS comes with PortMaster. It keeps the port launchers and the port folders in **two different places** on the SD card:

1. Open **PortMaster** on the handheld while on Wi-Fi, and download **love_11.5** under **Options → Runtime Manager**. If it isn't listed there, install the free LÖVE game **100 Lil Jumps** from PortMaster; that downloads the runtime too.
2. Unzip `SkyDash.zip` on your computer.
3. Copy **`Sky Dash.sh`** into **`ROMS/Ports/`** on the SD card.
4. Copy the **`skydash`** folder into **`ports/`** at the top level of the SD card. Create that folder if it isn't there yet.
5. If your games are on a second card in the TF2 slot, use `ROMS/Ports/` and `ports/` on **that** card instead.
6. Start **Sky Dash** from **Explore Content → Ports**.

When you update later, copy only the new `skydash.love` into `ports/skydash`. Your progress is in `ports/skydash/conf`, so keep that folder.

(These folders match what PortMaster itself uses on muOS: `/mnt/mmc/ROMS/Ports` and `/mnt/mmc/ports`, or `/mnt/sdcard/...` for a second card.)

## Controls

| Button        | In a run              | In menus                     |
| ------------- | --------------------- | ---------------------------- |
| A (or B, X, Up) | Jump (hold to jump higher), press again in the air to double jump | Select |
| B             | Jump                  | Back                         |
| D-pad         |                       | Move · Left/Right change skin |
| L1 / R1       |                       | Change shop page             |
| Start         | Pause                 | Play / resume                |
| Select        | Pause                 | Back                         |
| Y             | Sound on/off          | Sound on/off                 |
| Select + Start | Quit (PortMaster hotkey) |                           |

## Building

```bash
bash handheld/build.sh
```

This zips `game/` into `skydash.love` and builds `SkyDash.zip` with the launcher (`port/Sky Dash.sh`), the controls file and the PortMaster metadata. To play on a computer instead, install LÖVE 11.5 and run `love handheld/game`.

The Fredoka font is used under the SIL Open Font License (`game/fonts/OFL.txt`).

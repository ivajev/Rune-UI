Rune UI
A UE4SS Lua mod for RuneScape: Dragonwilds.
Move, resize, fade and hide every part of the HUD, right in the game. With a new map, new rings and new bars in the game's own style.

INSTALL

The CurseForge app installs UE4SS 3.0.1, which does not start with the game. Use the newer UE4SS build from GitHub:

1. Go to the UE4SS experimental release on GitHub: https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/experimental-latest
2. Download the zip whose name starts with "UE4SS_v3.0.1-", not the zDEV zip.
3. Open the game folder: Steam\steamapps\common\RSDragonwilds\RSDragonwilds\Binaries\Win64
4. In the zip, copy dwmapi.dll and the ue4ss folder into Win64. They are at the top of the zip. Replace the old files.
5. Copy the RuneUI folder into Win64\ue4ss\Mods. Keep the name RuneUI.
6. Start the game and press F9.

Mods that change the HUD can conflict with Rune UI.

If you used HudEditor before version 0.60, remove the HudEditor folder and the "HudEditor : 1" line in mods.txt.

Rune UI does not show?

Open Win64\ue4ss\UE4SS.log. If it says "Fatal Error" or "timer: old UE4SS", do steps 1 to 4 again. The CurseForge app can put the old UE4SS back when it changes a mod.

KEYS

F9 opens the layout editor. It moves, resizes and hides the parts of the HUD.

PgUp, PgDn       select an element
Arrows           move it
Home, End        change the move step (1 to 100)
+ / -            change the size by 5%
, / .            change the opacity by 10% (100% to 20%)
Delete, Insert   hide, show it
Backspace        reset it
G                hide, show the grid
O                export: save the layout of the profile in use to runeui-layout.txt
I                import: load runeui-layout.txt into the profile in use
U                pick the folder of runeui-layout.txt: Desktop, game folder or own folder
F7               save, go to the next profile (1, 2, 3)
F5               Rune Skin
F8               Rune Map settings
F6               immersive mode settings
F9               save and close
] / [            zoom Rune Map in / out (also outside it)

A layout that hid the group of all notices in an older version has the row "All notices (group)". Press Insert on it to show the notices again.

For your own picture on the level badge, put avatar.png in the RuneUI folder.

With the mod Mod Menu, the Rune UI page is at Esc, MODS, Rune UI.

Share a layout

O makes runeui-layout.txt on your Desktop: the place, size, opacity and switch of each part, and the immersive wait time. A message in the F9 panel says where the file is.

To use a layout from another player:

1. Put runeui-layout.txt on your Desktop.
2. Open F9 and pick the profile with F7. The import replaces the layout of this profile.
3. Press I.

The old layout goes to runeui-layout-backup.txt, in the same folder. To get it back, rename that file to runeui-layout.txt and press I again.

U in F9 picks the folder for both files: Desktop (at first) or the game folder (Win64). To use a folder of your own, open runeui.txt and add a line under [general], for example "layoutpath = D:\Games\Layouts". Then U also offers Own folder.

Rune Skin (F5), Rune Map settings (F8) and immersive mode settings (F6):

Up, Down         select a setting
Left, Right      change it
Backspace        reset the settings of the panel
] / [            zoom Rune Map
F9               go to the layout editor
F5, F8, F6       save and close

SETTINGS

The panels (F5, F8, F6) explain the setting you select. Every setting is listed here:
https://github.com/ivajev/Rune-UI/blob/main/tools/MANUAL.md

FILES THAT THE MOD WRITES (IN WIN64)

runeui.txt                    Every setting; delete a line to get its default
runeui-layout.txt             The layout of one profile, written by O in F9 and read by I
runeui-layout-backup.txt      The layout that the last I replaced, next to runeui-layout.txt
ue4ss/Mods/RuneUI/Art         The pictures, written when one is missing or changed
ue4ss/Mods/RuneUI/config.txt  With Mod Menu, the copy of the page settings; do not edit it

Change seven keys in the [keys] part of runeui.txt: editor (F9), skin (F5), map (F8), camera (F6), profile (F7), zoomin (]) and zoomout ([). A key is F1 to F12, a letter, a digit, Insert, Delete, Home, End, PgUp, PgDn, [ or ]. A changed key works after a restart.

The mod does not use the network and does not start other programs.

MORE

Rune UI is free to use, and its code is open to read. You may change it and send your change to the author. You may not upload it again, publish a changed version, or use parts of it in another mod without the written permission of the author. See LICENSE.txt.

Created using intellectual property belonging to Jagex Limited under the terms of Jagex's Fan Content Policy. This content is not endorsed by or affiliated with Jagex.

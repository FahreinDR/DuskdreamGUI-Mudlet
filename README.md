# DuskdreamGUI for Mudlet

A Wrayth-style DragonRealms interface for [Mudlet](https://www.mudlet.org), played through Lich.

**Download:** grab **`DuskdreamGUI.mpackage`** from the [latest release](../../releases/latest).
It includes the Lich scripts it needs (they're also in the [`lich/`](lich) folder).

Inside Mudlet, `gui-help` shows all of this (click a section, or `gui-help <section>`).

![DuskdreamGUI in Mudlet](docs/screenshot.png)

<sub>The Themes button: pick a theme and every panel, window and color follows it.</sub>

<img src="docs/themes.png" alt="Theme selection" width="360">

*Playing in Genie instead? See [DuskdreamGUI for Genie](https://github.com/FahreinDR/DuskdreamGUI-Genie-NoLich) (no Lich needed).*

---

## What you get

- **Themed sidebar:** portrait with name, race, guild and circle; vitals; hands and prepared spell; compass with open exits; stance figure; status icons; injury doll (external/internal wounds and scars); current room with players and creatures; active spells; a lag dot that shows reply time.
- **Windows** (Windows button): ESP with channel tabs and colors, Conversation, Whispers, Arrivals, Deaths, Atmospherics, Lich Scripts, Skills, Inventory, Titles, Highlights. Movable, resizable, dockable. **Right-click a window's title bar to lock it in place** (or unlock it to move it again).
- **Themes:** every panel, window, icon and highlight color follows the theme you pick.
- **Highlights** (`hl`): player colors by guild (from Elanthipedia, LOOK and titles), Spouse/Enemy/Friend categories, an Unknown color for players with no known guild, and every metal, wood, fabric, leather, bone, gem and stone colored by type.
- **Sorted inventory:** `inv` lists your gear head to toe, by slot.

## Installing

1. In Mudlet, make a new profile named **exactly after your character** (`YOURCHARNAME`).
   Lich opens Mudlet in the profile with the character's name.
2. In that profile, open the **Package Manager** (the Packages button), choose **Install from file**, and select `DuskdreamGUI.mpackage`.
3. Copy the Lich scripts into Lich (once):

   | Command | |
   |---|---|
   | `gui-install-lich` | copies `mudlet-bridge`, `mudlet-inv` and `mudlet-titles` into Lich's `scripts/custom` |
   | `gui-install-lich <folder>` | the same, if Lich isn't in a usual place, e.g. `gui-install-lich C:\Ruby4Lich5\Lich5` |

## Setting up Lich for Mudlet

Mudlet isn't one of Lich's built-in front ends, so you add it as a custom one, once:

1. Open Lich, go to **Manual Entry**, enter your account and password, click **Connect**, and pick your character.
2. Choose **Custom** and tick **Custom launch command**.
3. Launch command (the path to your `Mudlet.exe`, then the profile name):

   ```
   "C:\Users\<you>\AppData\Local\Mudlet\Mudlet.exe" --profile YOURCHARNAME
   ```

   Working directory (the folder `Mudlet.exe` is in):

   ```
   C:\Users\<you>\AppData\Local\Mudlet
   ```

   To find `Mudlet.exe`: right-click your Mudlet shortcut → **Open file location**.
4. Tick **Save this info for quick game entry** (and **Mark as favorite**), then **Play**.

From then on, in **Saved Entry** click your Custom entry. Lich logs in and opens Mudlet in your profile, already attached.

## Every login

1. In Lich, **Saved Entry** → your Custom entry. Mudlet opens and attaches.
2. In the game, start the bridge (it feeds the sidebar and the windows):

   ```
   ;mudlet-bridge
   ```

   Add `mudlet-bridge` to your Lich autostart list to skip this step.

If Mudlet opened but didn't attach (the profile isn't named after the character, or you opened Mudlet yourself before Lich logged in), attach by hand with `gui-connect YOURCHARNAME`.

**Using the LichConnect package too?** It attaches instead, and its GemStone windows overlap this interface. `gui-lichconnect off` turns those off (its connection keeps working); reopen the profile afterwards. `gui-lichconnect on` undoes it.

## Highlights

| Command | |
|---|---|
| `hl add <text> <category>` | e.g. `hl add PLAYERNAME friend`, `hl add titanese fabric` |
| `hl remove <text>` | remove a word or a player's category; turns off a material word |
| `hl on <word>` | turn a material word back on |
| `hl guild <name> <guild>` | set a player's guild (yours always wins) |
| `hl color <category> <#hex>` | change a category's color |
| `hl color <guild> <#hex>` | change a guild's color, e.g. `hl color paladin #9FB4E6` |
| `hl new <category> [name]` | a new category (`name` makes it a player category) |
| `hl list [category]` | categories, or one category's entries |
| `hl materials [refresh]` | material word counts, or re-read them from Elanthipedia |
| `hl refresh` | re-read player guilds from Elanthipedia |
| `hl window` | the Highlights window |

Player colors: Spouse/Enemy → guild → your categories → Unknown.
Guilds come from Elanthipedia, then LOOK ("a Human Barbarian"), then titles.

## Inventory

| Command | |
|---|---|
| `i` / `inv` / `inventory` | your gear head to toe, by slot (hover for full names) |
| `inv raw` | the game's own paragraph |
| `inv slots full` | teaches the slots (costs roundtime); run once, and after gear changes |

## Your portrait

Put a picture named after the character here:

```
<Mudlet profiles>/YOURCHARNAME/DuskdreamGUI_data/portraits/YOURCHARNAME.png
```

Portrait shape, about **112 × 140** pixels (4:5). Bigger pictures are scaled down; other shapes are stretched, so crop to 4:5 first. To show it right away: `lua DRUI.updatePortrait()`.

## Fixing problems

| Problem | Try |
|---|---|
| Sidebar frozen | Is the bridge running? `;list`, then `;mudlet-bridge`. Another script may have paused it: `;unpause mudlet-bridge` |
| Mudlet didn't attach | Is the profile named after the character? Then `gui-connect YOURCHARNAME` |
| Lich scripts missing | `gui-install-lich` (or `gui-install-lich <Lich folder>`) |
| GemStone windows showing | LichConnect is installed: `gui-lichconnect off` |
| Inventory window empty | Needs `mudlet-inv` (`gui-install-lich`) and the bridge |

Settings live in the profile's `DuskdreamGUI_data` folder and are kept if the package is removed.

## Commands

| Command | |
|---|---|
| `gui-help [section]` | the help; `gui-help all` for everything |
| `gui-install-lich [folder]` | copy the Lich scripts into Lich |
| `gui-connect [name]` | fallback: attach to Lich by hand |
| `gui-lichconnect on\|off` | LichConnect's GemStone windows (if it's installed) |
| `hl ...` | highlights |
| `inv` / `inv raw` | sorted inventory |

## Credits

If you need help, contact Fahrein.

DuskdreamGUI builds on the work of others:

- **[Lich](https://github.com/elanthia-online)** (Elanthia Online): the scripting engine the Lich scripts run on; `mudlet-inv` uses Lich's DragonRealms helpers.
- **LichConnect**: showed how Mudlet attaches to a Lich session (Lich's session file); DuskdreamGUI attaches the same way.
- **[Mudlet](https://www.mudlet.org)**: the client, and its Geyser interface toolkit.
- **[Elanthipedia](https://elanthipedia.play.net)**: player guilds, guild titles and material lists, read through its public API.
- **Wrayth**: the layout and features it's modeled on; the starting highlight colors are adapted from Wrayth settings.

DragonRealms, Wrayth and Elanthipedia belong to Simutronics. DuskdreamGUI is a fan-made project, not affiliated with or endorsed by Simutronics.

## Building from source

```
python build/build.py
```

Builds `dist/DuskdreamGUI.mpackage` from `src/` and `lich/`. The help text shown by `gui-help` (and the package's `README.txt`) lives in `build/helpdoc.py`.

## License

MIT — see [LICENSE](LICENSE).

# Free UI — published versions

Newest first. Each section is what was sent to CurseForge.

## Free UI 0.4.2

- **New icon**: the whole Free suite has new icons, one object per addon in the same colours. Update Free Hub too: the setup window shows its icons.

## Free UI 0.4.1

- **Chat windows side by side** no longer overlap after a reload on tall screens (1440p and more): the game placed them before the interface had its real size, a little closer together each time. They now come back where you left them.
- The first login puts the chat windows of an affected character back on the layout once. A window you move afterwards stays where you put it.
- **Another screen**: the chat windows are placed again when the width of the screen changes too, not only its height.

## Free UI 0.4.0

- **Aura packs have their place**: with the Free Auras rogue pack, the layout keeps its place under the character. The swing bars go right above the action bars and the cast bar above the pack, so nothing is drawn over it any more.
- **Aura pack of your class** (new switch in the Layout step, on by default, needs Free Auras and ForeverAuras): after the reload the import window opens; click Import and the pack goes to its place on its own.
- **One profile per class when needed**: a class whose pack shows the combo points (Rogue, Druid) gets its own profile ("Free UI Rogue") for the unit frames and the swing bars, so your other characters keep theirs.
- **Data bar** as wide as the action bars above it, side bars included.
- **1080p and 1200p screens**: the minimap column is shorter, so the raid frames above the chat (8 groups) are not hidden under it.
- **Very wide screens (32:9)**: the party has room for its debuffs, and the raid sits further left and a little lower.
- The class resource bar no longer touches the cast bar.
- **The right size on 1440p and 4K screens**: the game limits its own scale, so everything was bigger than planned (1.2 times at 1440p). Free UI now sets the real pixel-perfect scale and keeps it after a reload, a loading screen or a change of resolution.
- **Size of the interface** (Layout step): 100%, 110% or 120%; the layout is computed for the size you pick. `/freeui scale 100`, `110` or `120` changes it at once, `/freeui scale off` gives the game its own scale back.
- **Drop-down lists in Free Hub**: clicking a line of an open list works again.

## Free UI 0.3.2

- **Narrower options**: rows, tabs and the side list are tighter, so the options fit in a much smaller Free Hub window.

## Free UI 0.3.1

- Replaces 0.3.0, which was packaged with the previous version number and an unfinished changelog.
- **Nothing moves in a fight**: the game frames Free UI places are left alone during combat (protected or not) and placed again when the fight ends.
- **Alerts and loot rolls** are no longer moved by Free UI: they keep the game's own place. The Toasts switch still hides them.
- **Game popups** (new step 4 of the window, all off by default): hide the toasts (achievements, objectives, rare loot), the boss banner, the zone text and the talking head. The frames are only held transparent, never removed; each switch applies at once.

## Free UI 0.2.0

- **Layout pass**: a failed placement pass no longer leaves the layout frozen until the next reload.

## Free UI 0.1.3

- **Game menu (Escape)**: in the suite's colours (graphite, ember line, flat buttons), with soft shadow, gradient buttons and an ember outline under the mouse, and a **Free UI** button that opens Free Hub (or the Free UI window), as ElvUI does. /freeui menu turns it off.
- **Windows in combat**: the options window closes when a fight starts and opens again when it ends (open in a fight, it could not be closed and Escape only emptied it).
- Shared library LibFreeLayout 3 (one switch for every Free addon's move mode).
- **Centre of the screen, lower and smaller**: from the action bars up, the swing timers (off hand, main hand, ranged), the cast bar and the class power, then a place kept for the Free Auras class column (it grows upward from there, up to 320 px); player and target frames (250 x 48) on both sides, 50 px lower, with their cast bar, pet and target of target. Nothing overlaps any more (checked on every screen size).
- The Free Auras class column is moved to its place when the layout is applied (Free Auras 1.2.1).

## Free UI 0.1.2

- **Layout**: unit frames, their auras and the party / raid frames 60 px lower; action bar 5 is a fourth row of 12 under bar 4 (it stood upright beside the chat); bars 3 and 2 line up with the four rows, top and bottom, 6 px further from the centre. Checked on every screen size: nothing overlaps.
- Free Hub's "Setup wizard" now opens this window: one setup for the suite.

## Free UI 0.1.1

- Layout: Details! windows now take their place too (Details! kept putting them back where it had saved them).

## Free UI 0.1.2

- **Layout**: unit frames, their auras and the party / raid frames 60 px lower; action bar 5 is a fourth row of 12 under bar 4 (it stood upright beside the chat); bars 3 and 2 line up with the four rows, top and bottom, 6 px further from the centre. Checked on every screen size: nothing overlaps.
- Free Hub's "Setup wizard" now opens this window: one setup for the suite.

## Free UI 0.1.1

- Layout: Details! windows now take their place too (Details! kept putting them back where it had saved them).

## Free UI 0.1.0

First version.

- One install for the whole Free suite: the CurseForge app brings every module with it.
- **Choose your modules** at the first login: every Free addon with a switch, a short description and its icon; Apply enables or disables them and reloads the interface. The switches are the same as the Free Hub list (change one, the other follows) and change this character only.
- Warns when another addon already does a module's job (ElvUI, Bartender4, Dominos, Plater, Chattynator, Bagnon...).
- Apply now saves the choice before the reload (the game kept the modules on), and says after the reload if a change did not take.
- Per character: every new character gets the window at its first login.
- Switches show what the game will load next time (they could look on for a module already turned off).
- On this server UnitName gives only the first name, so a change "for this character" can be refused by the game: Free UI checks each change, says which did not take, and keeps the chooser open. "All my characters" changes them all.
- Comes back any time: Free Hub > Free UI, or `/freeui`.
- **Three steps, one reload**: 1. Modules, 2. Layout, 3. Game settings, then "Apply and reload". `/freeui` opens it again, `/freeui layout` opens the Layout step.
- **Layout for your screen**: pixel-perfect scale, every module on a "Free UI" profile (your own profiles stay), with a picture of the result. Chat in one window with tabs or windows side by side; meters from the game or from Details!. Pick the screen size when the game gives none.
- **The game's own frames** go with the layout: the complete buff frame top right, quests under it, the damage meter windows (or Details!) bottom right, stance and pet bars, group finder eye, zone button, and the top of the screen tidied (zone status, breath, errors, raid warnings, alerts and loot rolls, loss of control). They are put back after Edit Mode and after a fight.
- **Game settings**: the settings most players change, each with its current and recommended value; the old values are kept (Free Hub's wizard can put them back).
- The quest tracker (and the other game frames of the layout) go back to their place whenever the game moves them, not only after Edit Mode.

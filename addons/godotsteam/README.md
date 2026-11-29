# GodotSteam (GDExtension)

Steamworks bindings for this project. The game does not need Steam to run: the
addon is optional at every level, and `Core/Input/SteamInputDetector.gd` falls back
to its environment and joypad probes when the API is absent.

## What is here

| file | what it is |
| --- | --- |
| `godotsteam.gdextension` | the extension manifest, trimmed to the Windows x86_64 libraries this project ships |
| `win64/libgodotsteam.windows.template_debug.x86_64.dll` | editor / debug build |
| `win64/libgodotsteam.windows.template_release.x86_64.dll` | exported-game build |
| `win64/steam_api64.dll` | Valve's redistributable, Steamworks SDK 1.65 |

GodotSteam's own editor updater (`plugin/`) is deliberately **not** shipped: it
exists to download new binaries over the committed ones, and the extension does not
need it - "this GDExtension does not have to be enabled as it is always present if
the addon is there".

Built from [`codeberg.org/godotsteam/godotsteam`](https://codeberg.org/godotsteam/godotsteam)
(v4.24, branch `godot4`) against `godot-cpp` 4.5 with the Steamworks SDK 1.65 —
the same pairing the official `g472` editor builds use. Only the Windows x86_64
libraries are committed (`compatibility_minimum = "4.4"`); a Linux or macOS
checkout simply loads no library and plays without the Steam API.

To regenerate the binaries:

```powershell
git clone --depth 1 --single-branch -b godot4 https://codeberg.org/godotsteam/godotsteam.git
cd godotsteam
git submodule update --init --depth 1
cmd /c "call vcvars64.bat && python -m SCons platform=windows target=template_debug  api_version=4.5 arch=x86_64"
cmd /c "call vcvars64.bat && python -m SCons platform=windows target=template_release api_version=4.5 arch=x86_64"
```

then copy `bin/*.dll`, `sdk/redistributable_bin/win64/steam_api64.dll` and
`godotsteam.gdextension` into this folder as laid out above.

## The Steam edition of Godot ships an older `steam_api64.dll`

`C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\steam_api64.dll` is an
older SDK build (it lacks `SteamAPI_SteamInput_v007` and 19 other exports this
extension imports). Windows resolves a DLL's imports **by base name** and reuses a
module the process already has loaded, so in the Steam-flavoured editor the
extension binds against that stale copy and fails with:

```
ERROR: Can't open dynamic library: .../addons/godotsteam/win64/libgodotsteam.windows.template_debug.x86_64.dll
       Error 127: The specified procedure could not be found.
```

Two ways out, both local to the machine and neither needed by CI:

- run the project on a standard Godot build (it has no `steam_api64.dll` next to
  `godot.exe`, so the addon's `[dependencies]` preload wins), or
- copy this folder's `win64/steam_api64.dll` over the editor's copy (needs
  administrator rights, and only replaces a strictly older, strictly smaller file
  with the 1.65 superset the editor's own Steam features also work with).

Exported games are unaffected: the export includes this folder's `steam_api64.dll`
next to the executable.

## Running it from the editor without Steam

The extension initialises Steam once, lazily, from
`Scenes/BattleScene/ControllerOptionBinding.gd` (`Steam.steamInitEx`). Outside a
Steam launch that call fails and is treated as "no Steam Input", which is the
correct answer - the Controller page then offers in-game remapping. To exercise the
Steam path from the editor, add a `steam_appid.txt` containing `480` (Valve's
Spacewar test app) next to `godot.exe` and have the Steam client running.

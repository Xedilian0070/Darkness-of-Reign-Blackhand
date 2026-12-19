# Darkness of Reign — Blackhand

**Test 8 / 0.8 Windows widescreen and focus compatibility project**

A fan-made compatibility mod for an existing, matching Dark Reign + Rise of the Shadowhand installation. This repository includes the Blackhand launcher, local patch recipe, resource verifier, optional menu-audio tool, source code and tests. It does **not** include the game executable, renderer DLL, expansion assets, original artwork, audio, third-party installers, or saves.

## What's included

- A version-locked one-byte executable patch plus the Test 8 desktop-sized display settings.
- Uses the existing GOG DirectX 1–7 wrapper with windowed presentation, fit scaling and aspect correction disabled. The executable and display configuration are recreated from the user's own files.
- The original Test 8 Alt+Tab focus helper and optional Ctrl+Alt+F8 restore request.
- A direct launcher for isolating the focus helper.
- Checks of 23 expansion-resource files.
- An optional local menu sound utility for muting or using your own 16-bit PCM WAV. Music is not bundled.
- A preflight that does not edit the game, SHA-256 checks, backup and rollback support.
- Windows and Linux Python tests plus Windows PowerShell/C# compilation and focus-timer checks.

## Installation

Requires a matching legitimate Dark Reign installation (GOG build from the Test 8 baseline), Python 3.10+, and on Windows, Windows PowerShell with .NET Framework / Add-Type. Close Dark Reign before installation.

Download this repository separately, then run the read-only check first from the repository folder:

```powershell
python install.py --game "C:\Games\Dark Reign"
```

If all checks pass, apply:

```powershell
python install.py --game "C:\Games\Dark Reign" --apply
```

The game folder is the one directly containing `dkreign.exe`, `ddraw.dll`, `dark/` and `dxcfg.ini`. A previously installed Test 8 folder uses `Game/` as that location. Your working game and data must already be present. Use `--keep-display` if you have a custom display profile. Unknown executable, wrapper, display (unless kept) or expansion-resource hashes stop the installer before changes.

The new launcher **Launch Blackhand.cmd** appears inside the game folder. Double-click it; the existing portable launcher stays untouched. If focus recovery causes trouble, try **Launch Blackhand Direct.cmd**. Set your Windows desktop to 1920×1080 if that's your target. Verify the in-game viewport, UI proportions and mouse alignment on your monitor.

Your save folder is preserved. Keep a separate copy of your original installation and use a fresh test save before modifying game files. The installer writes a timestamped backup inside the game folder; to restore, run:

```powershell
python install.py --game "C:\Games\Dark Reign" --restore "C:\Games\Dark Reign\Blackhand-backup-..."
```

If a file changed after installation, rollback stops rather than overwriting it. Restore such files manually after retaining your newer copy. Obsolete 0.6/0.7 executable copies are not included.

## Verification and limits

The supplied Test 8 archive was completely extracted and hashed. Comparison with the user's original upload showed 1,473 unchanged shared files, two changed shared files (`dkreign.exe` and `dxcfg.ini`) and no changed shared game-data assets. The executable changes exactly one byte. The rendering wrapper is byte-identical to the original. All 23 listed expansion resources match.

The installer reproduced the supplied executable and display profile byte-for-byte, passed an idempotence check and restored the starting files. The owner's earlier test rating was 9.5/10; two recorded non-zero process exit values are not enough to diagnose a crash. See [audit and checklist](docs/TEST8-AUDIT.md).

This is a desktop-size widescreen presentation configuration. The game engine's true internal render resolution, gameplay on Windows 10/11, every resolution, focus switching, frame rate, and Linux/Wine support are **not** guaranteed by archive inspection or automated unit tests. Original art/menu proportions may remain or stretch. No game runtime is present in public CI; runtime testing is a separate task.

## Development

- `install.py`: read-only audit, patch, backups and restore.
- `patches/test8.json`: exact game version hashes, one-byte change, renderer expectation and display recipe.
- `tools/`: original Test 8 C# focus timer and Win32 helper, resource checks, audio bank utility, safer launchers.
- `tests/`: Python unit tests and Windows PowerShell/C# compile/timer checks.
- `.github/workflows/check.yml`: automated checks.

Run `python -m unittest discover -s tests -v`. On Windows PowerShell, also run `powershell -NoProfile -File tests/test_windows.ps1` (subject to local execution policy). Use a locally owned game copy for integration tests, never publish the game files.

## Rights

Unofficial fan compatibility project; all original Dark Reign intellectual property and the GOG compatibility wrapper belong to their respective owners. Only the project's custom code, small patch/configuration metadata and verification hashes are included. Original project code has no selected license yet; see [NOTICE](NOTICE.md). AI coding assistants can use [AGENTS.md](AGENTS.md) for contribution guidance.

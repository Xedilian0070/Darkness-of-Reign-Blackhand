# Test 8 audit

## Verified archive / file checks

- All 1,494 supplied archive files were extracted, read and SHA-256 hashed without an archive error; expanded content totals 514,218,248 bytes.
- 1,473 common source files are unchanged compared to the user's earlier original archive. Only the game executable and the display configuration differ among shared files. New files include launcher/helper source, logs and local rollback copies; redundant game executable copies, installers, registry scripts and personal logs are not published here.
- Exact executable match after application: 3,852,288 bytes, 32-bit Intel Windows PE.
- Exact original renderer match: 1,638,400 bytes, 32-bit GOG DirectX 1–7 wrapper. The DLL is not redistributed.
- Executable imports present in the user's local folder or expected Windows system libraries: ANet, DirectDraw, DirectInput, GDI, ImageHlp, kernel, Miles, C runtime, Smacker, User32 and WinMM. Runtime loading on Windows still needs to be exercised. The PE import table was inspected.
- All 23 expansion resource checks passed.
- Independent fixture test applied the recipe to the original game executable and configuration, reproduced the supplied Test 8 outputs byte-for-byte, then performed a repeat audit (zero pending writes) and restored the originals.
- Six Python unit tests passed locally. GitHub workflow also compiles the C# helpers using Windows PowerShell, parses PowerShell scripts and runs focus timer checks without game assets.

## Findings / decisions

- The supplied config requests display=desktop, presentation=windowed, aspect=disabled, scaling=fit. This is an observable wrapper configuration, not proof of engine-native 1920×1080 rendering. The single-byte binary difference alone does not establish that.
- The earlier test logs recorded two non-zero exits (0x15BC086D and 0x15100C37). They are not enough to establish whether the exits were crashes, intentional closes or application-specific return values. No Windows runtime execution was performed in the Linux inspection environment.
- Preserve the original tested Focus.cs behaviour rather than silently change activation semantics. The new direct launcher provides a control test without the helper. Keep the original Test 8 archive.
- The old Check.ps1 overwrote its explicit -Game argument and could repair resources even with -TestOnly. This repo fixes those two bugs. Shared expected wrapper hash is aligned with the Test 8 wrapper.
- The earlier archive contains a GOG wrapper, third-party audio/video/game modules, original game files and full executable rollback copies. None are published. Instead, the installer validates the player's locally supplied game assets.

## Windows gameplay acceptance checklist

1. On a clean compatible Windows 10/11 PC, test direct launch, then focus-helper launch.
2. At 1920×1080 and desktop scaling 100%, check that the viewport reaches screen edges without distracting borders. Check actual viewport/HUD proportions, aim/click alignment and scrolling at all four corners; check 125%/150% DPI separately.
3. Start one base-game campaign mission and one Rise of the Shadowhand Instant Action match; verify faction assets, unit commands, construction, AI and resource collection. Make no unsupported assumption that the controls or water rules were changed in Test 8.
4. Alt+Tab at menu and in an active skirmish; wait, return, and repeat while screen sharing. Test Ctrl+Alt+F8 only when the window is stuck. If game closes, keep private local Blackhand logs and report the exit value and exact repro. Compare direct launcher.
5. Save, reload, and progress the campaign. Test audio and music; provide your own licensed WAV if using the optional menu audio tool.
6. Repeat with other display sizes and hardware. Record FPS if measured, not an invented minimum.
7. Test rollback in a disposable matching folder; confirm original executable/config hashes and saves are preserved.

## Linux / future compatibility

The Python installer and patch tests are cross-platform. The game and focus helper remain Windows PE / Win32-specific. A Wine or native Linux release requires separate testing and, for a native engine, an independently authorized compatible implementation. Do not ship proprietary binaries or claim native Linux support merely because CI passes on Ubuntu.

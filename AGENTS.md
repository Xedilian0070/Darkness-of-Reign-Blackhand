# AI coding agent guidance

- This is a compatibility mod for a user-owned Dark Reign + Rise of the Shadowhand installation, not a standalone recreation.
- Read README and docs/TEST8-AUDIT.md before changes. No original game binaries, DLLs, maps, art, music, saves, personal logs or installer bundles in Git.
- Preserve the Test 8 baseline. Apply binary edits only when source and output SHA-256 match. Do not guess offsets on other editions.
- Keep Windows desktop-size display and the optional Alt+Tab helper independent; do not claim native 1920x1080 internal engine resolution from wrapper settings.
- Back up affected files before changing; never alter saves or silently change global system/registry/security/VPN settings.
- Run Python unit tests and Windows PowerShell/C# checks. Validate with the licensed local game only, never upload game data in CI.
- Explicitly distinguish archive/static checks, automated tests and real Windows gameplay. Report logs and observed behaviour rather than promising universal performance.

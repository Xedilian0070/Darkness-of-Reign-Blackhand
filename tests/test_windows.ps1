$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
# Parse every PowerShell source without executing local game/installer scripts.
foreach($script in Get-ChildItem -LiteralPath (Join-Path $root 'tools') -Filter '*.ps1'){
 $tokens=$null;$errors=$null
 [void][System.Management.Automation.Language.Parser]::ParseFile($script.FullName,[ref]$tokens,[ref]$errors)
 if($errors.Count){throw "$($script.Name): $($errors -join '; ')"}
}
Add-Type -Path (Join-Path $root 'tools\Focus.cs')
Add-Type -Path (Join-Path $root 'tools\MenuBank.cs')
function Assert([bool]$condition,[string]$message){if(!$condition){throw $message}}
# Exercise the exact user-tested timer without opening a real game window.
$t=New-Object ReturnTimer
Assert (!$t.Tick($true,$false,0)) 'Initial activation must not queue a reminder.'
Assert (!$t.Tick($false,$false,100)) 'No reminder while away.'
Assert (!$t.Tick($true,$false,200)) 'Refocus must wait.'
Assert (!$t.Tick($true,$false,549)) 'Refocus before 350 ms.'
Assert ($t.Tick($true,$false,550)) 'Expected one delayed reminder.'
Assert (!$t.Tick($true,$false,700)) 'Reminder must not repeat on stable focus.'
Assert (!$t.Tick($true,$true,800)) 'Manual request should also wait.'
Assert ($t.Tick($true,$false,1150)) 'Manual reminder expected after delay.'
# MenuBank guard rejects malformed inputs before writing.
$rejected=$false
try {[void][MenuBank]::Build((New-Object byte[] 32),$null,-1,$false)}catch{$rejected=$true}
Assert $rejected 'Malformed menu bank was accepted.'
Write-Host 'PowerShell parsing, C# compilation, focus timer and invalid audio-bank checks passed.'

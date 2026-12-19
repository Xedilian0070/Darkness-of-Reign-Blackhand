# Shared local installer helpers. No admin rights or system modifications.
$script:ExpectedDllSha256 = '55347B815EA2110103085738F2ACAA8047CCA8A4A9EC59EC31E211B0309DA084'
function Test-GameFolder([string]$Folder) {
 if ([string]::IsNullOrWhiteSpace($Folder)) { return $false }
 try {
  return ((Test-Path -LiteralPath (Join-Path $Folder 'dkreign.exe') -PathType Leaf) -and
          (Test-Path -LiteralPath (Join-Path $Folder 'dark') -PathType Container))
 } catch { return $false }
}
function Get-GameFolder {
 $parent = Split-Path -Parent $PSScriptRoot
 $grandparent = Split-Path -Parent $parent
 $candidates = @($parent, (Join-Path $parent 'Dark Reign'))
 if ($grandparent) { $candidates += @($grandparent,(Join-Path $grandparent 'Dark Reign')) }
 foreach ($candidate in $candidates) {
  if (Test-GameFolder $candidate) { return (Get-Item -LiteralPath $candidate).FullName }
 }
 $dialog = New-Object System.Windows.Forms.OpenFileDialog
 $dialog.Title = 'Select dkreign.exe in your existing extracted game folder'
 $dialog.Filter = 'Dark Reign executable (dkreign.exe)|dkreign.exe'
 $dialog.FileName = 'dkreign.exe'
 $dialog.CheckFileExists = $true
 $dialog.Multiselect = $false
 $dialog.InitialDirectory = $parent
 try {
  if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
  $selected = $dialog.FileName
  $folder = Split-Path -Parent $selected
  if ([IO.Path]::GetFileName($selected) -ine 'dkreign.exe' -or -not (Test-GameFolder $folder)) {
   throw 'Select dkreign.exe in the folder that also contains the dark data folder.'
  }
  return (Get-Item -LiteralPath $folder).FullName
 } finally { $dialog.Dispose() }
}
function Assert-GameClosed {
 if (Get-Process -Name dkreign -ErrorAction SilentlyContinue) { throw 'Close Dark Reign completely before installing or restoring the graphics wrapper.' }
}
function Copy-DifferentPath([string]$Source, [string]$Destination) {
 if ([IO.Path]::GetFullPath($Source) -ieq [IO.Path]::GetFullPath($Destination)) { return }
 $parent = Split-Path -Parent $Destination
 [void](New-Item -ItemType Directory -Path $parent -Force)
 [IO.File]::Copy($Source,$Destination,$true)
}
function Save-RendererSnapshot([string]$Game, [string]$Folder) {
 if (Test-Path -LiteralPath $Folder) { throw "Snapshot already exists: $Folder" }
 [void](New-Item -ItemType Directory -Path $Folder)
 $manifest = @()
 foreach ($name in @('ddraw.dll','ddraw.ini')) {
  $src = Join-Path $Game $name
  $exists = Test-Path -LiteralPath $src -PathType Leaf
  $hash = $null
  if ($exists) {
   $hash = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
   [IO.File]::Copy($src, (Join-Path $Folder $name), $false)
  }
  $manifest += [pscustomobject]@{name=$name;present=$exists;sha256=$hash}
 }
 $manifest | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $Folder 'manifest.json') -Encoding UTF8
}
function Read-RendererSnapshot([string]$Folder) {
 $manifest = Get-Content -LiteralPath (Join-Path $Folder 'manifest.json') -Raw | ConvertFrom-Json
 $manifest = @($manifest)
 if ($manifest.Count -ne 2 -or @($manifest | Where-Object {$_.name -eq 'ddraw.dll'}).Count -ne 1 -or @($manifest | Where-Object {$_.name -eq 'ddraw.ini'}).Count -ne 1) { throw 'Invalid backup manifest.' }
 foreach ($entry in $manifest) {
  if ($entry.present) {
   $file = Join-Path $Folder $entry.name
   if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ine $entry.sha256) { throw "Backup file missing or changed: $($entry.name)" }
  }
 }
 return $manifest
}
function Restore-RendererSnapshot([string]$Game, [string]$Folder) {
 $manifest = @(Read-RendererSnapshot $Folder)
 foreach ($entry in $manifest) {
  $dest = Join-Path $Game $entry.name
  if ($entry.present) {
   [IO.File]::Copy((Join-Path $Folder $entry.name),$dest,$true)
  } elseif (Test-Path -LiteralPath $dest -PathType Leaf) {
   Remove-Item -LiteralPath $dest -Force
  }
 }
}

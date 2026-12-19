param([string]$Game,[string]$Source,[switch]$TestOnly)
$ErrorActionPreference='Stop'
$folder=$PSScriptRoot
if([string]::IsNullOrWhiteSpace($Game)){$Game=Split-Path -Parent $PSScriptRoot}
$report=Join-Path $folder 'Expansion-report.txt'
$files=Import-Csv -LiteralPath (Join-Path $PSScriptRoot 'resources.csv')
function Write-Result([string]$message){
 Write-Host $message
 Add-Content -LiteralPath $report -Value $message -Encoding UTF8
}
function Select-GameLocation([string]$label){
 $pick=New-Object Microsoft.Win32.OpenFileDialog
 $pick.Title=$label
 $pick.Filter='Dark Reign|dkreign.exe'
 $pick.FileName='dkreign.exe'
 if($pick.ShowDialog() -eq $true){return (Split-Path -Parent $pick.FileName)}
}
function Find-ResourceProblems {
 foreach($f in $files){
  $p=Join-Path $Game $f.path
  if(![IO.File]::Exists($p)){Write-Result "Missing $($f.path)";$f}
  elseif((Get-FileHash -LiteralPath $p).Hash -ne $f.hash){Write-Result "Different $($f.path)";$f}
 }
}
try{
 if(!$TestOnly){Add-Type -AssemblyName PresentationFramework}
 if(!$Game){
  if([IO.File]::Exists((Join-Path $folder 'dkreign.exe'))){$Game=$folder}
  else{$Game=Select-GameLocation 'Choose your working dkreign.exe (option 7)'}
 }
 if(!$Game){exit 0}
 if(Get-Process -Name dkreign -ErrorAction SilentlyContinue){throw 'Close the game and run the check again.'}
 $exe=Join-Path $Game 'dkreign.exe'
 if(![IO.File]::Exists($exe)){throw 'Missing game executable.'}
 Set-Content -LiteralPath $report -Encoding UTF8 -Value "Expansion check $(Get-Date -Format s)"
 Write-Result "Game executable SHA256 $((Get-FileHash -LiteralPath $exe).Hash)"
 $cfg=Join-Path $Game 'TACTICS.CFG'
 if(![IO.File]::Exists($cfg)){throw 'TACTICS.CFG missing. Verify the game installation.'}
 $before=[IO.File]::ReadAllBytes($cfg)
 $encoding=[Text.Encoding]::GetEncoding(28591)
 $text=$encoding.GetString($before)
 $section=[regex]::Match($text,'(?ims)^\[EngineSetup\].*?(?=^\[|\z)')
 if(!$section.Success){throw 'Missing EngineSetup in TACTICS.CFG.'}
 $updated=$section.Value
 foreach($k in @('HomeDir','GameName')){
  $want=if($k -eq 'HomeDir'){'.'}else{'dark'}
  $pattern=[regex]::new('(?im)^[ \t]*'+$k+'[ \t]*=[ \t]*([^\r\n]*)')
  if($pattern.Matches($updated).Count -ne 1){throw "Unexpected $k setting. No change made."}
  if($pattern.Match($updated).Groups[1].Value.Trim() -ne $want){
   Write-Result "$k differs from uploaded defaults"
   $updated=$pattern.Replace($updated,"$k=$want",1)
  }else{Write-Result "$k matches uploaded defaults"}
 }
 $bad=@(Find-ResourceProblems)
 $fixPath=$updated -cne $section.Value
 if($bad.Count -or $fixPath){
  if($TestOnly){Write-Result "TestOnly: differences found; no game resources changed.";exit 1}
  if(!$TestOnly){
   $answer=[Windows.MessageBox]::Show("Found $($bad.Count) resource differences. Restore affected resources from a clean extracted copy and reset any changed game data paths? Changed files will be backed up.",'Repair expansion resources','YesNo')
   if($answer -ne 'Yes'){exit 0}
   if($bad.Count){$Source=Select-GameLocation 'Select dkreign.exe in a separate clean extraction of the original archive'}
  }
  foreach($f in $bad){
   if(!$Source){throw 'Clean source required.'}
   $src=Join-Path $Source $f.path
   if((Get-FileHash -LiteralPath $src).Hash -ne $f.hash){throw "Source does not match the original upload for $($f.path)."}
  }
  $backup=Join-Path $Game ('Expansion-backup-'+[guid]::NewGuid().ToString('N'))
  [void][IO.Directory]::CreateDirectory($backup)
  Write-Result "Backup folder $([IO.Path]::GetFileName($backup))"
  foreach($f in $bad){
   $dest=Join-Path $Game $f.path
   $saved=Join-Path $backup $f.path
   [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($saved))
   [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
   if([IO.File]::Exists($dest)){[IO.File]::Copy($dest,$saved)}
   [IO.File]::Copy((Join-Path $Source $f.path),$dest,$true)
   Write-Result "Restored $($f.path)"
  }
  if($fixPath){
   [IO.File]::Copy($cfg,(Join-Path $backup 'TACTICS.CFG'))
   $new=$text.Remove($section.Index,$section.Length).Insert($section.Index,$updated)
   [IO.File]::WriteAllBytes($cfg,$encoding.GetBytes($new))
   Write-Result 'Reset game data paths'
  }
  if(@(Find-ResourceProblems).Count){throw 'Some resources still differ.'}
 }
 Write-Result "All $($files.Count) expansion resources match the uploaded copy."
 if(!$TestOnly){
  Write-Result 'Launching the normal menu using the selected game folder. No renderer changes.'
  $p=Start-Process -FilePath $exe -WorkingDirectory $Game -PassThru
  $p.WaitForExit()
  Write-Result "Game exit $($p.ExitCode)"
  $log=Join-Path $Game 'tactics.log'
  if(Test-Path -LiteralPath $log){
   Get-Content -LiteralPath $log -Tail 3000 | Where-Object {$_ -match 'addon|expansion|spriteex|deftxtex|art requirements|LAUNCH:|packmnex'} | Select-Object -Last 25 | ForEach-Object {Write-Result $_}
  }
 }
}catch{Write-Host $_.Exception.Message;exit 1}

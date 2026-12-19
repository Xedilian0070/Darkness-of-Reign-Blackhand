#!/usr/bin/env python3
"""Audit / install Blackhand Test 8 using only a player-owned matching game."""
from __future__ import annotations
import argparse, csv, datetime, hashlib, json, os, shutil, struct, sys, tempfile, uuid
from pathlib import Path

ROOT=Path(__file__).resolve().parent
MANIFEST=json.loads((ROOT/"patches/test8.json").read_text())
TOOLS=("Focus.cs","Check.ps1","Common.ps1","Menu.ps1","MenuBank.cs","Check expansion.cmd","Menu audio.cmd","resources.csv")
LAUNCHERS=("Launch Blackhand.cmd","Launch Blackhand Direct.cmd")

def digest(data): return hashlib.sha256(data).hexdigest()

def local(root,rel,required=True):
    """Resolve known file names even on case-sensitive hosts, without escapes."""
    rel=Path(rel)
    if rel.is_absolute() or ".." in rel.parts or not rel.parts:
        raise ValueError(f"Invalid path: {rel}")
    p=root.resolve()
    for part in rel.parts:
        match=p/part
        if not match.exists() and p.is_dir():
            candidates=[c for c in p.iterdir() if c.name.casefold()==part.casefold()]
            if len(candidates)>1: raise ValueError(f"Ambiguous path: {rel}")
            if candidates: match=candidates[0]
        p=match
    if not p.resolve().is_relative_to(root.resolve()):
        raise ValueError(f"Path outside game folder: {rel}")
    if required and not p.is_file(): raise FileNotFoundError(p)
    return p

def apply_patch(data,recipe):
    if len(data)!=recipe["size"]:raise ValueError("Unexpected game executable size.")
    h=digest(data)
    if h==recipe["after_sha256"]:return data
    if h!=recipe["before_sha256"]:raise ValueError("Unrecognized executable build; no files changed.")
    out=bytearray(data)
    for edit in recipe["edits"]:
        offset=edit["offset"]
        if not 0<=offset<len(out) or out[offset]!=edit["before"]:
            raise ValueError("Patch offset verification failed.")
        out[offset]=edit["after"]
    result=bytes(out)
    if digest(result)!=recipe["after_sha256"]:raise ValueError("Output hash mismatch.")
    return result

def display_bytes(profile):
    data=("\r\n".join(profile["lines"])+"\r\n").encode("ascii")
    if digest(data)!=profile["after_sha256"]:raise ValueError("Display recipe hash mismatch.")
    return data

def pe32_machine(data):
    if len(data)<64 or data[:2]!=b"MZ":raise ValueError("Not a Windows PE file")
    p=struct.unpack_from("<I",data,60)[0]
    if p+26>len(data) or data[p:p+4]!=b"PE\x00\x00":raise ValueError("Invalid PE header")
    machine=struct.unpack_from("<H",data,p+4)[0]
    magic=struct.unpack_from("<H",data,p+24)[0]
    if (machine,magic)!=(0x14c,0x10b):raise ValueError("Expected 32-bit Intel Windows PE.")
    return machine

def check_resources(game):
    with (ROOT/"tools/resources.csv").open(newline="") as f:
        rows=list(csv.DictReader(f))
    errors=[]
    for row in rows:
        try:
            actual=digest(local(game,row["path"]).read_bytes())
            if actual.lower()!=row["hash"].lower():errors.append(row["path"]+" (hash mismatch)")
        except FileNotFoundError: errors.append(row["path"]+" (missing)")
    if errors: raise ValueError("Expansion resource check failed: "+", ".join(errors))
    return len(rows)

def plan(game,keep_display=False):
    m=MANIFEST
    exe=local(game,m["executable"]["path"])
    before=exe.read_bytes();pe32_machine(before)
    patched=apply_patch(before,m["executable"]);pe32_machine(patched)
    renderer=local(game,m["renderer"]["path"])
    rd=renderer.read_bytes();pe32_machine(rd)
    if len(rd)!=m["renderer"]["size"] or digest(rd)!=m["renderer"]["sha256"]:
        raise ValueError("Renderer differs from the tested GOG wrapper. No files changed.")
    for rel in m["required"]:local(game,rel)
    print(f"Verified {check_resources(game)} expansion resources.")
    print("32-bit game and matching local GOG renderer verified.")
    print("Executable:", "Test 8 already applied" if before==patched else "matching base; 1-byte Test 8 patch verified")
    changes={}
    def queue(path,data):
        if not path.exists() or path.read_bytes()!=data:changes[path]=data
    queue(exe,patched)
    if not keep_display:
        p=local(game,m["display"]["path"])
        if digest(p.read_bytes()) not in m["display"]["known_sha256"]:
            raise ValueError("Custom dxcfg.ini detected. Use --keep-display to preserve it; no files changed.")
        queue(p,display_bytes(m["display"]))
    for name in TOOLS:
        queue(local(game,"Tools/"+name,False),(ROOT/"tools"/name).read_bytes())
    for name in LAUNCHERS:
        queue(local(game,name,False),(ROOT/"tools"/name).read_bytes())
    return changes

def write_atomic(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    fd,name=tempfile.mkstemp(dir=path.parent,prefix=".blackhand-")
    try:
        with os.fdopen(fd,"wb") as handle:handle.write(data)
        os.replace(name,path)
    finally:
        if os.path.exists(name):os.unlink(name)

def game_running():
    # Windows built-in process list; do not kill or change any user process.
    if os.name!="nt":return False
    import subprocess
    result=subprocess.run(["tasklist","/FI","IMAGENAME eq dkreign.exe","/FO","CSV","/NH"],capture_output=True,text=True,check=True)
    return "dkreign.exe" in result.stdout.lower()

def install(game,changes):
    if not changes:print("Already installed.");return
    if game_running():raise ValueError("Close Dark Reign before applying changes.")
    backup=game/("Blackhand-backup-"+datetime.datetime.now().strftime("%Y%m%d-%H%M%S")+"-"+uuid.uuid4().hex[:6])
    backup.mkdir()
    records=[]
    for dest,data in changes.items():
        rel=dest.relative_to(game)
        present=dest.is_file()
        if present:
            b=backup/rel;b.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(dest,b)
            before=digest(b.read_bytes())
        else:before=None
        records.append({"path":rel.as_posix(),"before":before,"after":digest(data)})
    (backup/"manifest.json").write_text(json.dumps(records,indent=2)+"\n")
    written=[]
    try:
        for dest,data in changes.items():write_atomic(dest,data);written.append(dest)
    except Exception:
        for dest in reversed(written):
            b=backup/dest.relative_to(game)
            if b.exists():shutil.copy2(b,dest)
            else:dest.unlink(missing_ok=True)
        raise
    print(f"Installed {len(written)} files. Rollback backup: {backup}")

def restore(game,backup):
    if game_running():raise ValueError("Close Dark Reign before rollback.")
    if backup.resolve().parent!=game or not backup.name.startswith("Blackhand-backup-"):
        raise ValueError("Select an installer-created backup in the game folder.")
    rows=json.loads((backup/"manifest.json").read_text()); todo=[]
    for row in rows:
        p=local(game,row["path"])
        if digest(p.read_bytes())!=row["after"]:raise ValueError(f"Changed since install: {row['path']}; restore manually after backup.")
        data=None
        if row["before"] is not None:
            data=local(backup,row["path"]).read_bytes()
            if digest(data)!=row["before"]:raise ValueError(f"Damaged backup: {row['path']}")
        todo.append((p,data))
    # All validation precedes any restore.
    for p,data in reversed(todo):
        if data is None:p.unlink()
        else:write_atomic(p,data)
    print(f"Restored {len(todo)} files. Backup retained.")

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--game",type=Path,required=True,help="Folder containing dkreign.exe and dark/")
    action=ap.add_mutually_exclusive_group()
    action.add_argument("--apply",action="store_true")
    action.add_argument("--restore",type=Path,help="Installer-created Blackhand-backup-* directory")
    ap.add_argument("--keep-display",action="store_true")
    args=ap.parse_args()
    game=args.game.resolve()
    if args.restore:restore(game,args.restore);return
    changes=plan(game,args.keep_display)
    if args.apply:install(game,changes)
    else: print(f"Read-only audit complete. {len(changes)} files would change with --apply.")
if __name__=="__main__":
    try:main()
    except (OSError,ValueError) as exc:sys.exit(f"Blackhand stopped: {exc}")

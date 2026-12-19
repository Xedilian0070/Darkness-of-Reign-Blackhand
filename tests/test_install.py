import importlib.util, tempfile, unittest, struct, pathlib, hashlib
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import install

class PatchTests(unittest.TestCase):
    def test_exact_version_locked_change(self):
        original=b"test\x00binary"; result=b"test\x0abinary"
        recipe={"size":len(original),"before_sha256":install.digest(original),"after_sha256":install.digest(result),
                "edits":[{"offset":4,"before":0,"after":10}]}
        self.assertEqual(install.apply_patch(original,recipe),result)
        self.assertEqual(install.apply_patch(result,recipe),result)
        with self.assertRaises(ValueError):install.apply_patch(b"test\x01binary",recipe)
    def test_actual_profile(self):
        row=install.MANIFEST["display"]
        out=install.display_bytes(row)
        self.assertEqual(install.digest(out),row["after_sha256"])
        self.assertIn(b"display=desktop\r\n",out)
        self.assertIn(b"presentation=windowed\r\n",out)
        self.assertIn(b"aspect=disabled\r\n",out)
    def test_pe_header(self):
        a=bytearray(256);a[:2]=b"MZ";struct.pack_into("<I",a,60,64)
        a[64:68]=b"PE\x00\x00";struct.pack_into("<H",a,68,0x14c);struct.pack_into("<H",a,88,0x10b)
        self.assertEqual(install.pe32_machine(a),0x14c)
        struct.pack_into("<H",a,68,0x8664)
        with self.assertRaises(ValueError):install.pe32_machine(a)
    def test_safe_paths(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);(root/"DARK").mkdir();(root/"DARK"/"test.txt").write_text("hello")
            self.assertEqual(install.local(root,"dark/TEST.txt").read_text(),"hello")
            with self.assertRaises(ValueError):install.local(root,"../outside",False)
    def test_install_restore(self):
        with tempfile.TemporaryDirectory() as d:
            game=Path(d).resolve();p=game/"present.txt";q=game/"new.txt"
            p.write_bytes(b"original")
            install.install(game,{p:b"changed",q:b"new"})
            self.assertEqual(p.read_bytes(),b"changed");self.assertEqual(q.read_bytes(),b"new")
            backup=next(game.glob("Blackhand-backup-*"))
            install.restore(game,backup)
            self.assertEqual(p.read_bytes(),b"original");self.assertFalse(q.exists())
    def test_public_manifest_no_game_data(self):
        row=install.MANIFEST["executable"]
        self.assertEqual(len(row["edits"]),1)
        self.assertEqual(row["edits"][0]["after"],10)

if __name__=="__main__":unittest.main()

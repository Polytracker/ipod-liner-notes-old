"""
Offline checks for art_fetch.py's artist folders: the quick check that
stops at the first music file finds the same folders as reading them all.

  python -m unittest discover tests
"""
import os, sys, tempfile, unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
os.environ.setdefault("XDG_CONFIG_HOME", tempfile.mkdtemp())

import art_fetch as af  # noqa: E402


class ArtistFolders(unittest.TestCase):
    def test_same_folders_as_reading_every_file(self):
        with tempfile.TemporaryDirectory() as d:
            music = Path(d)
            files = ["Air/Moon Safari/01.FLAC", "Air/folder.jpg", "Bonobo/CD1/Disc/01.mp3",
                     "Covers Only/cover.jpg", "Hidden/.cache/01.mp3", "Loose/01.m4a",
                     ".rockbox/x.mp3", "Empty/Album/notes.txt"]
            for f in files:
                (music / f).parent.mkdir(parents=True, exist_ok=True)
                (music / f).write_bytes(b"x")
            old = [c for c in sorted((p for p in music.iterdir() if p.is_dir()), key=lambda p: p.name.casefold())
                   if next(af.iter_audio_files(c), None) is not None]
            self.assertEqual(af.get_artist_folders(music), old)
            self.assertEqual([p.name for p in old], ["Air", "Bonobo", "Loose"])


if __name__ == "__main__":
    unittest.main()

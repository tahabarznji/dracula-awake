"""Run with: python3 -m unittest discover -s tests
Ported from RemoteTests.swift in the original macOS app."""
import importlib.machinery
import importlib.util
import unittest
from pathlib import Path

_path = str(Path(__file__).resolve().parent.parent / "bin" / "dracula")
_spec = importlib.util.spec_from_loader("dracula_cli", importlib.machinery.SourceFileLoader("dracula_cli", _path))
cli = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cli)


class CommandTests(unittest.TestCase):
    def cmd(self, text):
        command, minutes, _ = cli.parse(text.split())
        return command, minutes

    def test_commands(self):
        self.assertEqual(self.cmd("start"), ("start", None))
        self.assertEqual(self.cmd("start --hours 8 --json"), ("start", 480))
        self.assertEqual(self.cmd("start --hours 0.5"), ("start", 30))
        self.assertEqual(self.cmd("start --minutes 90"), ("start", 90))
        self.assertEqual(self.cmd("start --no-limit"), ("start", 0))
        self.assertEqual(self.cmd("stop --json"), ("stop", None))
        self.assertEqual(self.cmd("status"), ("status", None))
        self.assertEqual(self.cmd(""), ("help", None))
        self.assertTrue(cli.parse(["status", "--json"])[2])

    def test_bad_arguments(self):
        for bad in ["start --hours", "start --hours x", "start --hours -1", "start --hours nan",
                    "start --minutes 99999", "start --hours 8 9", "stop now", "dance"]:
            with self.assertRaises(cli.Bad, msg=bad):
                cli.parse(bad.split())


if __name__ == "__main__":
    unittest.main()

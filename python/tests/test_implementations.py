import os
import subprocess
import sys
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "same_answers.py"


def start(implementation, count, seed):
    environment = dict(os.environ, ULTIMATE_DATETIME_IMPLEMENTATION=implementation, PYTHONIOENCODING="utf-8")
    return subprocess.Popen([sys.executable, "-X", "faulthandler", str(SCRIPT), str(count), str(seed)], env=environment, stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, universal_newlines=True, encoding="utf-8")


class Implementations(unittest.TestCase):
    def test_same_answers(self):
        """The compiled extension and ctypes give the same results and errors for random operations"""
        count, seed = int(os.environ.get("SAME_ANSWERS_COUNT", 3000)), int(os.environ.get("SAME_ANSWERS_SEED", 1))
        runs = {name: start(name, count, seed) for name in ("compiled", "ctypes")}
        output = {name: run.communicate() for name, run in runs.items()}
        if runs["compiled"].returncode and "_compiled" in output["compiled"][1] and \
                os.environ.get("ULTIMATE_DATETIME_IMPLEMENTATION") != "compiled":
            self.skipTest("the compiled extension was not built")
        for name, run in runs.items():
            self.assertEqual(run.returncode, 0, output[name][1])
            self.assertIn("implementation: " + name, output[name][1])
        lines = [output[name][0].splitlines() for name in ("compiled", "ctypes")]
        self.assertGreater(len(lines[0]), count * 10)
        for number, (one, other) in enumerate(zip(*lines)):
            if one != other:
                self.fail("line %d\ncompiled: %s\nctypes:   %s\nafter:\n%s" % (number, one, other, "\n".join(lines[0][max(0, number - 12):number])))
        self.assertEqual(len(lines[0]), len(lines[1]))


if __name__ == "__main__":
    unittest.main()

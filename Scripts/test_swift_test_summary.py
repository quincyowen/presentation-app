import unittest
from swift_test_summary import summary, is_green


class SummaryTests(unittest.TestCase):
    def test_last_line_wins(self):
        text = "Executed 3 tests, with 1 failure (0 unexpected)\n\t Executed 252 tests, with 0 failures (0 unexpected) in 36.7 seconds"
        self.assertEqual(summary(text), (252, 0))
        self.assertEqual(summary("Executed 1 test, with 0 failures"), (1, 0))

    def test_no_summary(self):
        self.assertIsNone(summary("Build complete!"))
        self.assertIsNone(summary(""))

    def test_is_green(self):
        self.assertTrue(is_green("Executed 252 tests, with 0 failures", 200))
        self.assertFalse(is_green("Executed 2 tests, with 0 failures", 3))
        self.assertFalse(is_green("Executed 5 tests, with 2 failures", 1))
        self.assertFalse(is_green("nothing", 0))


if __name__ == "__main__":
    unittest.main()

import unittest
from xctest_failures import failed_tests


class Tests(unittest.TestCase):
    def test_main(self):
        text = ("Test Case '-[PresentationCoreTests.LookTweenTests testEasing]' failed (0.1 seconds).\n"
                "Test Case '-[PresentationCoreTests.LookTweenTests testLinear]' passed (0.0 seconds).\n"
                "Test Case '-[PresentationCoreTests.CueTests testNext]' failed (0.0 seconds).\n"
                "Test Case '-[PresentationCoreTests.LookTweenTests testEasing]' failed (0.1 seconds).")
        self.assertEqual(failed_tests(text), ["LookTweenTests.testEasing", "CueTests.testNext"])

    def test_edges(self):
        self.assertEqual(failed_tests("Executed 3 tests, with 0 failures"), [])
        self.assertEqual(failed_tests(""), [])


if __name__ == "__main__":
    unittest.main()

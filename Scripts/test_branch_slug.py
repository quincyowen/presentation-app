import unittest
from branch_slug import branch_name


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(branch_name("Fix Stage Clock!"), "llm/fix-stage-clock")
        self.assertEqual(branch_name("Café 2", "cursor"), "cursor/caf-2")

    def test_edges(self):
        self.assertEqual(branch_name("***", "cursor"), "cursor/work")
        self.assertEqual(branch_name("a" * 39 + " bcd"), "llm/" + "a" * 39)


if __name__ == "__main__":
    unittest.main()

import unittest
from todo_scan import find_todos


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(find_todos("a\n// TODO: fix clock\nlet x = 1 // FIXME"), [(2, "TODO", "fix clock"), (3, "FIXME", "")])
        self.assertEqual(find_todos("# FIXME   handle NDI loss  "), [(1, "FIXME", "handle NDI loss")])

    def test_edges(self):
        self.assertEqual(find_todos("todo lowercase\nTODOS plural"), [])
        self.assertEqual(find_todos(""), [])


if __name__ == "__main__":
    unittest.main()

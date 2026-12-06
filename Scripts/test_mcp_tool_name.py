import unittest
from mcp_tool_name import valid_tool_name


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertTrue(valid_tool_name("set_output_look"))
        self.assertTrue(valid_tool_name("a"))
        self.assertTrue(valid_tool_name("a" * 64))

    def test_edges(self):
        self.assertFalse(valid_tool_name("SetLook"))
        self.assertFalse(valid_tool_name("a__b"))
        self.assertFalse(valid_tool_name("route_"))
        self.assertFalse(valid_tool_name("1go"))
        self.assertFalse(valid_tool_name("a" * 65))
        self.assertFalse(valid_tool_name(None))


if __name__ == "__main__":
    unittest.main()

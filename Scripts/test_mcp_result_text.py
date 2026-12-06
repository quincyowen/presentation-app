import unittest
from mcp_result_text import result_text


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(result_text({"content": [{"type": "text", "text": "ok"}, {"type": "image"}]}), "ok")
        self.assertEqual(result_text({"content": [{"type": "text", "text": "a"}, {"type": "text", "text": "b"}]}), "a\nb")

    def test_edges(self):
        self.assertEqual(result_text({"isError": True, "content": [{"type": "text", "text": "bad"}]}), "Error: bad")
        self.assertEqual(result_text({}), "")
        self.assertEqual(result_text({"isError": True, "content": []}), "")


if __name__ == "__main__":
    unittest.main()

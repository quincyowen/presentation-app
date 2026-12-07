import unittest
from env_unquote import env_unquote


class Tests(unittest.TestCase):
    def test_main(self):
        self.assertEqual(env_unquote('"hello world"'), "hello world")
        self.assertEqual(env_unquote("'x'"), "x")
        self.assertEqual(env_unquote('""'), "")

    def test_edges(self):
        self.assertEqual(env_unquote('"abc\''), '"abc\'')
        self.assertEqual(env_unquote('"'), '"')
        self.assertEqual(env_unquote(' "a" '), ' "a" ')


if __name__ == "__main__":
    unittest.main()

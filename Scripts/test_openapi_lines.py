import unittest
from openapi_lines import path_of, method_of


class PathTests(unittest.TestCase):
    def test_paths(self):
        self.assertEqual(path_of("  /v1/status:"), "/v1/status")
        self.assertEqual(path_of("  /v1/b:   "), "/v1/b")
        self.assertIsNone(path_of("    /v1/deep:"))
        self.assertIsNone(path_of("  get:"))
        self.assertIsNone(path_of(""))


class MethodTests(unittest.TestCase):
    def test_methods(self):
        self.assertEqual(method_of("    get:"), "GET")
        self.assertEqual(method_of("    delete:  "), "DELETE")
        self.assertEqual(method_of("    patch:\t"), "PATCH")
        self.assertIsNone(method_of("      get:"))
        self.assertIsNone(method_of("    getter:"))
        self.assertIsNone(method_of("  /v1/a:"))


if __name__ == "__main__":
    unittest.main()

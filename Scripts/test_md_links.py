import unittest
from md_links import relative_links


class RelativeLinksTests(unittest.TestCase):
    def test_keeps_relative_targets(self):
        text = "See [a](guide.txt), [b](https://x.com), [c](guide.txt#top), [d](#here), [e](img-e.png), [f](mailto:x@y)"
        self.assertEqual(relative_links(text), ["guide.txt", "img-e.png"])

    def test_no_links(self):
        self.assertEqual(relative_links("no links here"), [])
        self.assertEqual(relative_links("[x](#only-anchor)"), [])


if __name__ == "__main__":
    unittest.main()

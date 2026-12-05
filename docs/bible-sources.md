# Bible text sources

The app bundles three complete public-domain translations so an operator can type any reference and get slides. Copyrighted translations are not included.

| Translation | Edition | Download | License | Verses | Packed size |
|---|---|---|---|---|---|
| King James Version (KJV) | 1769 standardized text. The zip also contains the Apocrypha; those books are not packed. | [eng-kjv_usfm.zip](https://ebible.org/Scriptures/eng-kjv_usfm.zip) | Public domain. In the United Kingdom, printing the Authorized Version still needs permission from the privileged printers. That privilege does not apply outside the UK. | 31,102 | 1,216,725 bytes |
| World English Bible (WEB) | 2020 stable text, 66-book protocanon (`engwebp`) | [engwebp_usfm.zip](https://ebible.org/Scriptures/engwebp_usfm.zip) | Public domain. "World English Bible" is a trademark of eBible.org. The verse wording is unchanged, so the bundled text keeps that name. | 31,098 | 1,203,096 bytes |
| American Standard Version (ASV) | 1901 | [eng-asv_usfm.zip](https://ebible.org/Scriptures/eng-asv_usfm.zip) | Public domain | 31,086 | 1,214,257 bytes |

Packed total: **3,634,078 bytes** (about 3.5 MB), under the 15 MB budget.

eBible.org and the Crosswire Bible Society distribute these USFM files. Each zip's `copr.htm` states that the text is in the public domain. The packer is `Scripts/pack-bibles.py`. It keeps the Protestant canon, drops Strong's numbers, footnotes, and cross-references, and writes zlib-compressed JSON to `Sources/BibleText/Resources/{kjv,web,asv}.zlib`.

WEB and ASV leave a few verse numbers blank where that edition has no text (for example WEB has no Acts 8:37). The blank numbers stay in the file so later verses keep their real numbers. A lookup of a blank verse reports that it is not in that translation.

John 3:16 in the packed text:

- KJV: For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.
- WEB: For God so loved the world, that he gave his only born Son, that whoever believes in him should not perish, but have eternal life.
- ASV: For God so loved the world, that he gave his only begotten Son, that whosoever believeth on him should not perish, but have eternal life.

Regenerate the resources with:

```sh
python3 Scripts/pack-bibles.py
```

"""Validates the committed assets/timetable/ on its own, without the XML.

Run with: python3 -m unittest discover -s tool/timetable
"""
import json
import unittest

import convert_fet as fet

ASSETS = fet.DEFAULT_OUT


def read(name):
    return json.loads((ASSETS / name).read_text(encoding="utf8"))


class BundledAssetsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.index = read("index.json")

    def test_index_matches_the_files_on_disk(self):
        listed = {p["file"] for s in self.index["semesters"] for p in s["programmes"]}
        on_disk = {p.name for p in ASSETS.glob("*.json")} - {"index.json"}
        self.assertEqual(listed, on_disk)

    def test_schema_and_source_are_recorded(self):
        self.assertEqual(self.index["schema"], fet.SCHEMA)
        for semester in self.index["semesters"]:
            self.assertRegex(semester["sourceSha256"], r"^[0-9a-f]{64}$")

    def test_every_programme_file_is_consistent(self):
        for semester in self.index["semesters"]:
            for entry in semester["programmes"]:
                data = read(entry["file"])
                where = entry["file"]
                self.assertEqual(data["schema"], fet.SCHEMA, where)
                self.assertEqual(data["semester"], semester["id"], where)
                self.assertEqual(data["programme"], entry["code"], where)
                self.assertEqual(
                    [{"id": g["id"], "label": g["label"]} for g in data["groups"]],
                    entry["groups"], where,
                )
                self.assertTrue(data["groups"], where)

    def test_classes_are_well_formed_and_never_overlap(self):
        for path in ASSETS.glob("*--*.json"):
            for group in read(path.name)["groups"]:
                where = f"{path.name} {group['id']}"
                keys = [c["key"] for c in group["classes"]]
                self.assertEqual(len(keys), len(set(keys)), where)
                for c in group["classes"]:
                    self.assertIn(c["day"], range(1, 8), where)
                    self.assertTrue(0 <= c["start"] < c["end"] <= 24 * 60, where)
                    self.assertNotIn("teachers", c, where)
                ordered = sorted(group["classes"], key=lambda c: (c["day"], c["start"]))
                for a, b in zip(ordered, ordered[1:]):
                    if a["day"] == b["day"]:
                        self.assertLessEqual(a["end"], b["start"], where)


if __name__ == "__main__":
    unittest.main()

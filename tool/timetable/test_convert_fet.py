"""Run with: python3 -m unittest discover -s tool/timetable"""
import hashlib
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import convert_fet as fet

HOURS = ["08:00-08:50", "09:00-09:50", "10:00-10:50", "11.00-11:50"]


def hour(name, activity=None, subject="ABC12345 - Circuit Theory", tag="LECTURE FKTE",
         room="DK 3"):
    if activity is None:
        return f'<Hour name="{name}"/>'
    return (f'<Hour name="{name}"><Activity id="{activity}"/>'
            f'<Teacher name="Dr X"/><Subject name="{subject}"/>'
            f'<Activity_Tag name="{tag}"/><Room name="{room}"/></Hour>')


def group(name, days):
    body = "".join(f'<Day name="{d}">{"".join(hs)}</Day>' for d, hs in days)
    return f'<Subgroup name="{name}">{body}</Subgroup>'


def parse(*groups):
    xml = f'<Students_Timetable>{"".join(groups)}</Students_Timetable>'
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "x.xml"
        path.write_text(xml, encoding="utf8")
        errors, notes = [], []
        result = fet.parse_semester(path, errors, notes)
        return result, errors, notes


class ConverterTest(unittest.TestCase):
    def test_merges_consecutive_hours_of_one_activity(self):
        day = [hour(HOURS[0], 7), hour(HOURS[1], 7), hour(HOURS[2]), hour(HOURS[3], 9)]
        result, errors, _ = parse(group("UR1 - Y1G1 Automatic Subgroup", [("MONDAY", day)]))
        classes = result["UR1"][0]["classes"]
        self.assertEqual(errors, [])
        self.assertEqual([(c["start"], c["end"]) for c in classes], [(480, 590), (660, 710)])

    def test_reads_both_day_and_time_dialects(self):
        a = [hour("08:00 - 08:50", 1)]
        result, errors, _ = parse(group("UR1 - Y1G1 Automatic Subgroup", [("Tuesday", a)]))
        self.assertEqual(errors, [])
        self.assertEqual(result["UR1"][0]["classes"][0]["day"], 2)

    def test_key_ignores_activity_id_and_kind(self):
        def key(activity, tag):
            day = [hour(HOURS[0], activity, tag=tag)]
            result, _, _ = parse(group("UR1 - Y1G1 Automatic Subgroup", [("MONDAY", day)]))
            return result["UR1"][0]["classes"][0]["key"]

        self.assertEqual(key(1, "LECTURE FKTE"), key(99, "LABORATORY FKTE"))
        self.assertEqual(key(1, "LECTURE FKTE"), "ABC12345|1|480")

    def test_skips_empty_groups_and_strips_size_from_id(self):
        full = group("UR1 - Y1G1 (25) Automatic Subgroup", [("MONDAY", [hour(HOURS[0], 1)])])
        empty = group("UR1 - Y1G1 (10) Automatic Subgroup", [("MONDAY", [hour(HOURS[0])])])
        result, errors, notes = parse(full, empty)
        self.assertEqual(errors, [])
        self.assertEqual([g["id"] for g in result["UR1"]], ["ur1-y1g1"])
        self.assertEqual(len(notes), 1)

    def test_groups_sharing_a_name_keep_their_size(self):
        day = [("MONDAY", [hour(HOURS[0], 1)])]
        result, errors, _ = parse(
            group("UR1 - Y2G2 (20) Automatic Subgroup", day),
            group("UR1 - Y2G2 (30) Automatic Subgroup", day),
        )
        self.assertEqual(errors, [])
        self.assertEqual(
            [(g["id"], g["label"]) for g in result["UR1"]],
            [("ur1-y2g2-20", "Y2G2 (20)"), ("ur1-y2g2-30", "Y2G2 (30)")],
        )

    def test_group_name_variants(self):
        day = [("MONDAY", [hour(HOURS[0], 1)])]
        result, errors, _ = parse(
            group("UR4851001- Y1G1 Automatic Subgroup", day),
            group("UR6321001 - Y1 Cyberjaya Automatic Subgroup", day),
        )
        self.assertEqual(errors, [])
        self.assertEqual(sorted(result), ["UR4851001", "UR6321001"])
        self.assertEqual(result["UR6321001"][0]["label"], "Y1 Cyberjaya")

    def test_subject_without_code_falls_back_to_name(self):
        day = [("MONDAY", [hour(HOURS[0], 1, subject="MMT 21704 - Modelling")])]
        result, _, _ = parse(group("UR1 - Y1G1 Automatic Subgroup", day))
        entry = result["UR1"][0]["classes"][0]
        self.assertEqual((entry["code"], entry["key"]), ("", "mmt-21704-modelling|1|480"))

    def test_unknown_shapes_are_reported_not_guessed(self):
        _, errors, _ = parse(
            group("UR1 - Y1G1 Automatic Subgroup", [("FUNDAY", [hour(HOURS[0], 1)])]),
            group("UR1 - Y1G2 Automatic Subgroup", [("MONDAY", [hour("late", 2)])]),
            group("G1", [("MONDAY", [hour(HOURS[0], 3)])]),
        )
        self.assertEqual(len(errors), 3)

    def test_lecturer_names_are_never_written(self):
        day = [("MONDAY", [hour(HOURS[0], 1)])]
        result, _, _ = parse(group("UR1 - Y1G1 Automatic Subgroup", day))
        self.assertNotIn("Dr X", str(result))

    def test_empty_subject_name_is_reported(self):
        day = [hour(HOURS[0], 1, subject="   ")]
        result, errors, _ = parse(group("UR1 - Y1G1 Automatic Subgroup", [("MONDAY", day)]))
        self.assertEqual(result, {})
        self.assertEqual(len(errors), 1)
        self.assertIn("empty subject name", errors[0])


class BuildAndCheckTest(unittest.TestCase):
    SCRIPT = Path(fet.__file__)

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.xml = self.root / "s1.xml"
        self.xml.write_text(
            '<Students_Timetable>'
            + group("UR1 - Y1G1 Automatic Subgroup", [("MONDAY", [hour(HOURS[0], 1)])])
            + "</Students_Timetable>",
            encoding="utf8",
        )
        self.out = self.root / "out"

    def run_cli(self, *extra):
        return subprocess.run(
            [sys.executable, str(self.SCRIPT), "--out", str(self.out), *extra,
             "--semester", "s1", "Semester 1", str(self.xml)],
            capture_output=True, text=True,
        )

    def test_index_records_which_export_it_came_from(self):
        files, errors, _ = fet.build([("s1", "Semester 1", self.xml)])
        self.assertEqual(errors, [])
        semester = json.loads(files["index.json"])["semesters"][0]
        self.assertEqual(
            semester["sourceSha256"], hashlib.sha256(self.xml.read_bytes()).hexdigest()
        )

    def test_output_is_deterministic(self):
        first, _, _ = fet.build([("s1", "Semester 1", self.xml)])
        second, _, _ = fet.build([("s1", "Semester 1", self.xml)])
        self.assertEqual(first, second)

    def test_check_passes_when_current_and_fails_when_stale(self):
        self.assertEqual(self.run_cli().returncode, 0)
        self.assertEqual(self.run_cli("--check").returncode, 0)

        self.xml.write_text(
            self.xml.read_text(encoding="utf8").replace("Circuit Theory", "Renamed"),
            encoding="utf8",
        )
        result = self.run_cli("--check")
        self.assertEqual(result.returncode, 1)
        self.assertIn("out of date", result.stderr)

    def test_check_flags_a_leftover_file(self):
        self.run_cli()
        (self.out / "stale--UR9.json").write_text("{}", encoding="utf8")
        self.assertEqual(self.run_cli("--check").returncode, 1)

    def test_rejects_out_of_range_times_and_does_not_merge_missing_activity_id(self):
        import xml.etree.ElementTree as ET

        subgroup = ET.fromstring(
            """
            <Subgroup name="UR6523001 - Y1G1 (20)">
              <Day name="Monday">
                <Hour name="08:00-08:50"><Activity/><Subject name="EEE11111 - Alpha"/></Hour>
                <Hour name="09:00-09:50"><Activity/><Subject name="EEE22222 - Beta"/></Hour>
                <Hour name="25:99-30:88"><Activity id="9"/><Subject name="EEE33333 - Bad"/></Hour>
              </Day>
            </Subgroup>
            """
        )
        errors = []
        classes = fet.parse_classes(subgroup, errors)
        self.assertEqual(len(classes), 2)
        self.assertEqual([c["code"] for c in classes], ["EEE11111", "EEE22222"])
        self.assertEqual(len(errors), 1)
        self.assertIn("invalid hour", errors[0])


if __name__ == "__main__":
    unittest.main()

"""Unit tests for the shared contract runner (tools/ci/contracts.py)."""
from __future__ import annotations

import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import textwrap
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import contracts as c  # noqa: E402

GODOT_SETUP = """
      - uses: actions/checkout@v5
        with:
          ref: ${{ github.event.pull_request.head.sha || github.sha }}
          lfs: false
      - name: Install Godot
        run: |
          git lfs pull --include='godot/assets/**,art_requests/x/*.png'
          GH_TOKEN="${{ github.token }}" gh release download 4.6.1-stable -R godotengine/godot -p "Godot_v4.6.1-stable_linux.x86_64.zip" -O "$RUNNER_TEMP/godot.zip" --clobber || curl --fail --location -o "$RUNNER_TEMP/godot.zip" "https://github.com/godotengine/godot/releases/download/4.6.1-stable/Godot_v4.6.1-stable_linux.x86_64.zip"
          unzip -q "$RUNNER_TEMP/godot.zip" -d "$RUNNER_TEMP/engine"
          sudo apt-get update -qq
          sudo apt-get install -y xvfb libgl1-mesa-dri
"""


def workflow(steps, on="""  pull_request:
    paths:
      - 'godot/scripts/a*.gd'
      - 'tools/**'
      - '!tools/ignored.py'
  push:
    branches: [main]
""", job_extra=""):
    return textwrap.dedent(f"""\
name: Sample contract
"on":
{on}
jobs:
  verify:
    runs-on: ubuntu-24.04
    timeout-minutes: 7
{job_extra}    steps:
""") + GODOT_SETUP + steps


class Parsing(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())

    def write(self, text, name="sample.yml"):
        path = self.tmp / name
        path.write_text(text, encoding="utf-8")
        return path

    def load(self, text):
        saved = c.ROOT
        c.ROOT = self.tmp
        try:
            return c.load(self.write(text))
        finally:
            c.ROOT = saved

    def test_setup_lines_are_shared_and_tests_kept(self):
        contract = self.load(workflow("""      - name: Import and check
        run: |
          python3 tools/run_godot_import.py --engine "$RUNNER_TEMP/engine/Godot_v4.6.1-stable_linux.x86_64" \\
            --recovery-mode --timeout 600 --log-dir "$RUNNER_TEMP/import"
          python3 tools/check_a.py --engine "$RUNNER_TEMP/engine/Godot_v4.6.1-stable_linux.x86_64"
      - name: Keep logs
        if: always()
        uses: actions/upload-artifact@v6
        with:
          name: logs
          path: ${{ runner.temp }}/logs
"""))
        self.assertEqual([s.real for s in contract.steps], [False, True], "the install step only keeps its zip link")
        self.assertEqual(contract.steps[-1].script, 'mkdir -p "$RUNNER_TEMP/import"\n'
                         'python3 tools/check_a.py --engine "$RUNNER_TEMP/engine/Godot_v4.6.1-stable_linux.x86_64"')
        self.assertTrue(contract.imports)
        self.assertEqual(contract.apt, {"xvfb", "libgl1-mesa-dri"})
        self.assertEqual(contract.lfs_includes, {"godot/assets/**", "art_requests/x/*.png"})
        self.assertEqual(contract.engine_dirs, {"$RUNNER_TEMP/engine"})
        self.assertEqual(contract.timeout, 7)
        self.assertTrue(contract.on_push)

    def test_unfaithful_workflows_are_refused(self):
        cases = {
            "job strategy": workflow("      - run: echo hi\n", job_extra="    strategy:\n      matrix:\n        x: [1, 2]\n"),
            "uses actions/setup-node": workflow("      - uses: actions/setup-node@v4\n      - run: echo hi\n"),
            "expression": workflow("      - run: echo ${{ matrix.shard }}\n"),
            "step if": workflow("      - if: github.event_name == 'push'\n        run: echo hi\n"),
            "no test commands": workflow(""),
            "not a pull_request check": workflow("      - run: echo hi\n", on="  push:\n    branches: [main]\n"),
        }
        for reason, text in cases.items():
            with self.subTest(reason=reason):
                with self.assertRaises(c.Unsupported) as caught:
                    self.load(text)
                self.assertIn(reason.split()[0], str(caught.exception))

    def test_exact_head_checkout_lines_are_setup(self):
        contract = self.load(workflow("""      - name: Manual checkout
        env:
          VALIDATION_SHA: ${{ github.event.pull_request.head.sha }}
        run: |
          git init .
          git remote add origin "https://github.com/$GITHUB_REPOSITORY.git"
          GIT_LFS_SKIP_SMUDGE=1 git fetch --depth=1 origin "$VALIDATION_SHA"
          GIT_LFS_SKIP_SMUDGE=1 git checkout --detach FETCH_HEAD
          echo "$VALIDATION_SHA" > "$RUNNER_TEMP/sha"
"""))
        self.assertEqual(contract.steps[-1].script, 'echo "$VALIDATION_SHA" > "$RUNNER_TEMP/sha"')
        self.assertEqual(contract.steps[-1].env, {"VALIDATION_SHA": "$CONTRACT_SHA"})


    def test_heredoc_indentation_and_setup_side_effects_survive(self):
        contract = self.load(workflow("""      - name: Import and check
        run: |
          python3 tools/run_godot_import.py --engine "$RUNNER_TEMP/engine/Godot_v4.6.1-stable_linux.x86_64" --log-dir "$RUNNER_TEMP/logs/import"
          echo "abc  $RUNNER_TEMP/godot.zip" | sha256sum --check
          python3 - <<'PY'
          for x in [1, 2]:
              assert x
          PY
"""))
        script = contract.steps[-1].script
        self.assertIn('mkdir -p "$RUNNER_TEMP/logs/import"', script)
        self.assertIn("for x in [1, 2]:\n    assert x", script, "heredoc bodies keep their indentation")
        install = contract.steps[0].script
        self.assertIn('ln -sf "$CONTRACT_GODOT_ZIP" "$RUNNER_TEMP/godot.zip"', install)

    def test_bare_hydrate_runtime_assets_uses_runtime_includes(self):
        bare = textwrap.dedent("""\
name: Hydrate default
"on":
  pull_request:
    paths: ['godot/**']
jobs:
  verify:
    runs-on: ubuntu-24.04
    steps:
      - run: |
          python3 tools/hydrate_runtime_assets.py
          echo ok
""")
        contract = self.load(bare)
        self.assertEqual(contract.lfs_includes, {"godot/assets/**", "godot/addons/MetroidvaniaSystem/**"})


class Selection(unittest.TestCase):
    def test_github_glob_semantics(self):
        self.assertTrue(c.glob_match("godot/scripts/abc.gd", "godot/scripts/a*.gd"))
        self.assertFalse(c.glob_match("godot/scripts/sub/abc.gd", "godot/scripts/a*.gd"))
        self.assertTrue(c.glob_match("tools/x/y.py", "tools/**"))
        self.assertTrue(c.glob_match("a/b/c.png", "**/*.png"))
        self.assertTrue(c.glob_match("c.png", "**/*.png"))
        self.assertTrue(c.glob_match("tools/run_a_contract.py", "tools/run_*_contract.py"))

    def test_negation_and_ignore(self):
        self.assertFalse(c.filter_hits(["tools/ignored.py"], ["tools/**", "!tools/ignored.py"]))
        self.assertTrue(c.filter_hits(["tools/ignored.py", "tools/b.py"], ["tools/**", "!tools/ignored.py"]))
        self.assertFalse(c.filter_hits(["docs/a.md"], ["docs/**"], ignore=True))
        self.assertTrue(c.filter_hits(["docs/a.md", "godot/x.gd"], ["docs/**"], ignore=True))

    def contract(self, **kw):
        base = dict(id="x", name="x", source="x", pr_paths=["godot/**"], pr_ignore=None, push_paths=None,
                    on_push=False, steps=[c.Step("s", "true")], timeout=5)
        base.update(kw)
        return c.Contract(**base)

    def test_events(self):
        contract = self.contract()
        self.assertTrue(c.selected(contract, ["godot/a.gd"], "pull_request"))
        self.assertFalse(c.selected(contract, ["docs/a.md"], "pull_request"))
        self.assertFalse(c.selected(contract, ["godot/a.gd"], "push"), "push only when the workflow had a push trigger")
        self.assertTrue(c.selected(self.contract(on_push=True), ["godot/a.gd"], "push"))
        self.assertTrue(c.selected(contract, [], "workflow_dispatch"))
        self.assertTrue(c.selected(contract, ["tools/ci/contracts.py"], "pull_request"), "runner changes re-run everything")

    def test_push_inherits_pr_filters_only_without_override(self):
        inherited = self.contract(on_push=True)
        self.assertTrue(c.selected(inherited, ["godot/a.gd"], "push"))
        self.assertFalse(c.selected(inherited, ["docs/a.md"], "push"))
        explicit = self.contract(on_push=True, push_paths=["docs/**"])
        self.assertTrue(c.selected(explicit, ["docs/a.md"], "push"))
        self.assertFalse(c.selected(explicit, ["godot/a.gd"], "push"))
        self.assertFalse(c.selected(self.contract(on_push=True, push_paths=[]), ["godot/a.gd"], "push"))
        ignored = self.contract(on_push=True, pr_paths=None, pr_ignore=["docs/**"])
        self.assertFalse(c.selected(ignored, ["docs/a.md"], "push"))
        self.assertTrue(c.selected(ignored, ["godot/a.gd"], "push"))
        self.assertTrue(c.selected(self.contract(on_push=True, pr_paths=None), ["docs/a.md"], "push"))

    def test_plan_balances_by_minutes(self):
        contracts = [self.contract(id=f"c{i}") for i in range(6)]
        timings = {"c0": 40, "c1": 20, "c2": 10, "c3": 10, "c4": 5, "c5": 5}
        data = c.plan(contracts, ["godot/a.gd"], "pull_request", max_shards=8, per_shard_minutes=30, timings=timings)
        self.assertEqual(len(data["shards"]), 3)
        self.assertEqual(sorted(x for s in data["shards"] for x in s["contracts"]), [f"c{i}" for i in range(6)])
        self.assertLessEqual(max(s["estimate_minutes"] for s in data["shards"]), 40)
        self.assertEqual(c.plan(contracts, ["docs/a.md"], "pull_request", 8, timings=timings)["shards"], [])
        self.assertEqual(len(c.plan(contracts, ["godot/a.gd"], "pull_request", 2, timings=timings)["shards"]), 2)


@unittest.skipIf(os.name != "posix", "contract execution relies on Ubuntu bash and POSIX symlinks")
class Running(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.engine = self.tmp / "engine/Godot_v4.6.1-stable_linux.x86_64"
        self.engine.parent.mkdir(parents=True)
        self.engine.write_text("#!/bin/sh\necho engine $*\n", encoding="utf-8")
        self.engine.chmod(self.engine.stat().st_mode | stat.S_IEXEC)

    def contract(self, steps, **kw):
        base = dict(id=kw.pop("id", "demo"), name="demo", source="demo", pr_paths=None, pr_ignore=None, push_paths=None,
                    on_push=False, steps=steps, timeout=kw.pop("timeout", 5), engine_dirs={"$RUNNER_TEMP/godot"})
        base.update(kw)
        return c.Contract(**base)

    def test_engine_link_env_file_and_isolated_user_dir(self):
        contract = self.contract([
            c.Step("one", 'echo "GREETING=hi" >> "$GITHUB_ENV"\n"$RUNNER_TEMP/godot/Godot_v4.6.1-stable_linux.x86_64" --version'),
            c.Step("two", 'test "$GREETING" = hi\ntest "$XDG_DATA_HOME" = "$RUNNER_TEMP/xdg-data"\necho "$WHO" > "$RUNNER_TEMP/who"',
                   env={"WHO": "$GREETING-there"}),
        ])
        failed, log = c.run_contract(contract, self.engine, self.tmp / "work")
        self.assertIsNone(failed, log.read_text(encoding="utf-8"))
        self.assertIn("engine --version", log.read_text(encoding="utf-8"))
        self.assertEqual((self.tmp / "work/demo/who").read_text(encoding="utf-8").strip(), "hi-there")

    def test_failure_skips_rest_but_always_steps_run(self):
        contract = self.contract([
            c.Step("breaks", "false"),
            c.Step("skipped", 'touch "$RUNNER_TEMP/should-not-exist"'),
            c.Step("cleanup", 'touch "$RUNNER_TEMP/cleanup-ran"', always=True),
        ])
        failed, _ = c.run_contract(contract, self.engine, self.tmp / "work")
        self.assertIn("breaks", failed)
        self.assertFalse((self.tmp / "work/demo/should-not-exist").exists())
        self.assertTrue((self.tmp / "work/demo/cleanup-ran").exists())

    def test_pipefail_and_timeout(self):
        failed, _ = c.run_contract(self.contract([c.Step("pipe", "false | true")], id="pipe"), self.engine, self.tmp / "work")
        self.assertIsNotNone(failed, "bash runs with -eo pipefail like Actions")
        slow = self.contract([c.Step("slow", "sleep 5")], id="slow", timeout=0.02)
        failed, _ = c.run_contract(slow, self.engine, self.tmp / "work")
        self.assertIn("timeout", failed)

    def test_identical_pure_checks_run_once_per_shard(self):
        bin_dir = self.tmp / "bin"
        bin_dir.mkdir()
        counter = self.tmp / "count"
        fake = bin_dir / "npm"
        fake.write_text(f'#!/bin/sh\necho x >> "{counter}"\n', encoding="utf-8")
        fake.chmod(0o755)
        saved = os.environ["PATH"]
        os.environ["PATH"] = f"{bin_dir}{os.pathsep}{saved}"
        try:
            for name in ("first", "second"):
                failed, log = c.run_contract(self.contract([c.Step("npm", "npm test")], id=name), self.engine, self.tmp / "work")
                self.assertIsNone(failed, log.read_text(encoding="utf-8"))
        finally:
            os.environ["PATH"] = saved
        self.assertEqual(len(counter.read_text(encoding="utf-8").split()), 1)
        self.assertIn("[ci_once] reusing exit 0", (self.tmp / "work/second/contract.log").read_text(encoding="utf-8"))

    def test_godot_zip_link_and_restored_tracked_files(self):
        repo = self.tmp / "repo"
        repo.mkdir()
        for args in (["init", "-q"], ["config", "user.email", "t@t"], ["config", "user.name", "t"]):
            subprocess.run(["git", *args], cwd=repo, check=True)
        (repo / "artifact.json").write_text("committed\n", encoding="utf-8")
        subprocess.run(["git", "add", "."], cwd=repo, check=True)
        subprocess.run(["git", "commit", "-qm", "x"], cwd=repo, check=True)
        zip_file = self.tmp / "godot.zip"
        zip_file.write_bytes(b"zip")
        saved_root, saved_zip = c.ROOT, os.environ.get("CONTRACT_GODOT_ZIP")
        c.ROOT, os.environ["CONTRACT_GODOT_ZIP"] = repo, str(zip_file)
        try:
            contract = self.contract([c.Step("writes", 'ln -sf "$CONTRACT_GODOT_ZIP" "$RUNNER_TEMP/godot.zip"\n'
                                                       'cmp "$RUNNER_TEMP/godot.zip" "$CONTRACT_GODOT_ZIP"\n'
                                                       'echo changed > artifact.json')])
            failed, log = c.run_contract(contract, self.engine, self.tmp / "work")
        finally:
            c.ROOT = saved_root
            if saved_zip is None:
                os.environ.pop("CONTRACT_GODOT_ZIP", None)
            else:
                os.environ["CONTRACT_GODOT_ZIP"] = saved_zip
        self.assertIsNone(failed, log.read_text(encoding="utf-8"))
        self.assertEqual((repo / "artifact.json").read_text(encoding="utf-8"), "committed\n", "the next contract sees the commit")
        self.assertIn("restored tracked files", log.read_text(encoding="utf-8"))

    def test_github_env_heredoc(self):
        path = self.tmp / "env"
        path.write_text("A=1\nB<<EOF\nline1\nline2\nEOF\nC=x=y\n", encoding="utf-8")
        self.assertEqual(c.read_github_file(path), {"A": "1", "B": "line1\nline2", "C": "x=y"})


class Repository(unittest.TestCase):
    def test_every_committed_contract_is_runnable_and_lint_passes(self):
        self.assertEqual(c.lint(), 0)
        self.assertGreater(len(c.load_all()), 100)

    def test_timings_cover_most_contracts(self):
        timings = c.default_timings()
        ids = {contract.id for contract in c.load_all()}
        self.assertGreaterEqual(len(ids & set(timings)) / len(ids), 0.5)

    def test_runtime_resource_path_lint_rules(self):
        tmp = Path(tempfile.mkdtemp())
        scripts = tmp / "godot/scripts"
        scripts.mkdir(parents=True)
        # Clean runtime script + comments + non-runtime validation/preview scripts pass.
        (scripts / "clean_runtime.gd").write_text(
            '# FileAccess.file_exists("res://ignored_in_comment.gd")\n'
            'func ok() -> bool:\n'
            '    return ResourceLoader.exists("res://scripts/foo.gd")\n',
            encoding="utf-8",
        )
        (scripts / "sample_validation.gd").write_text(
            'var a = FileAccess.file_exists("res://assets/a.ogg")\n'
            'var b = AudioStreamOggVorbis.load_from_file("res://assets/a.ogg")\n',
            encoding="utf-8",
        )
        (scripts / "music_scene_preview.gd").write_text(
            'var s = AudioStreamOggVorbis.load_from_file("res://assets/audio/music/a.ogg")\n',
            encoding="utf-8",
        )
        # Ratchet cap on title_card.gd passes at 0 and at 5, fails at 6.
        (scripts / "title_card.gd").write_text("func ok(): pass\n", encoding="utf-8")
        self.assertEqual(c.lint_runtime_resource_paths(tmp), [])
        (scripts / "title_card.gd").write_text(
            "".join('var x%d = FileAccess.file_exists("res://scripts/a.gd")\n' % i for i in range(5)),
            encoding="utf-8",
        )
        self.assertEqual(c.lint_runtime_resource_paths(tmp), [])
        (scripts / "title_card.gd").write_text(
            "".join('var x%d = FileAccess.file_exists("res://scripts/a.gd")\n' % i for i in range(6)),
            encoding="utf-8",
        )
        self.assertEqual(len(c.lint_runtime_resource_paths(tmp)), 1)
        (scripts / "title_card.gd").write_text("func ok(): pass\n", encoding="utf-8")
        # New runtime violations are caught immediately.
        (scripts / "bad_exists.gd").write_text('var a = FileAccess.file_exists("res://scripts/x.gd")\n', encoding="utf-8")
        (scripts / "bad_ogg.gd").write_text('var s = AudioStreamOggVorbis.load_from_file(p)\n', encoding="utf-8")
        errors = c.lint_runtime_resource_paths(tmp)
        self.assertEqual(len(errors), 2)
        self.assertTrue(any("bad_exists.gd" in e for e in errors))
        self.assertTrue(any("bad_ogg.gd" in e for e in errors))

    def test_camera_and_specialized_suites_have_contract_coverage(self):
        contracts = {contract.id: contract for contract in c.load_all()}
        cam = contracts["room-camera-stability"]
        for chapter in (
            "godot/data/demo_ch03_saltwhite_archive.json",
            "godot/data/demo_ch04_broken_string_greenhouse.json",
            "godot/data/demo_ch05_obsidian_pilgrim_road.json",
            "godot/data/demo_ch06_silent_crown_core.json",
        ):
            self.assertTrue(c.selected(cam, [chapter], "pull_request"), f"room-camera-stability must trigger on {chapter}")

        expected_suites = {
            "world_material": ("w02-six-region-routes", "godot/scripts/world_rock_material.gd"),
            "parallax_layout": ("w02-six-region-routes", "godot/scripts/parallax_layout_validation.gd"),
            "ending_doors_beat": ("narrative-return-journey", "godot/scripts/ending_doors_beat_validation.gd"),
            "enemy_attack_motion": ("enemy-motion-transitions", "godot/scripts/enemy_attack_motion_validation.gd"),
            "player_action_sfx_sync": ("motion-melee-feedback", "godot/scripts/player_action_sfx_sync_validation.gd"),
        }
        for suite, (contract_id, trigger_path) in expected_suites.items():
            contract = contracts[contract_id]
            self.assertTrue(c.selected(contract, [trigger_path], "pull_request"), f"{contract_id} must trigger on {trigger_path}")
            self.assertTrue(
                any(f"--suite {suite}" in step.script for step in contract.steps),
                f"{contract_id} must run --suite {suite}",
            )


if __name__ == "__main__":
    unittest.main()

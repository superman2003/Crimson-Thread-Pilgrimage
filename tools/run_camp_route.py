#!/usr/bin/env python3
"""Play a fresh, damage-enabled C1 -> C2 -> C3 -> C5 route and restore the camp."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
STAGES = ("first_lamp", "canal_aqueduct", "archive_obsidian_camp", "camp_restore")


def checkpoint_args(directory, stage):
    save = directory / "earned_checkpoint.json"
    proof_file = directory / "checkpoint_proof.json"
    proof = json.loads(proof_file.read_text(encoding="utf-8"))
    digest = hashlib.sha256(save.read_bytes()).hexdigest()
    if proof["stage"] != stage or proof["save_sha256"] != digest or not proof["damage_enabled"]:
        raise SystemExit(f"Invalid earned checkpoint or proof at {directory}")
    return [f"--input-checkpoint={save}", f"--input-sha={digest}", f"--input-proof={proof_file}"]


def run_stage(command, directory, stage, inputs):
    directory.mkdir()
    log = directory / "runtime.log"
    # The game verifies the source process ID, save bytes, build, inventory and HP
    # on each handoff. Give each process a separate, empty user directory as well.
    with tempfile.TemporaryDirectory(prefix="ctp-camp-") as home, log.open("wb") as stream:
        env = dict(os.environ, APPDATA=home, LOCALAPPDATA=home, XDG_DATA_HOME=home,
                   XDG_CONFIG_HOME=home, XDG_CACHE_HOME=home)
        result = subprocess.run(
            [*command, f"--order-stage={stage}", f"--output={directory}", *inputs],
            env=env, timeout=600, stdout=stream, stderr=subprocess.STDOUT,
        )
    output = log.read_text(encoding="utf-8", errors="replace")
    errors = re.findall(r"^(?:SCRIPT ERROR|ERROR|USER ERROR|WARNING):.*", output, re.M)
    passed = re.search(rf"^SECOND_ORDER_STAGE stage={stage} .* deaths=0 failures=0$", output, re.M)
    if result.returncode or errors or not passed:
        print("\n".join(errors + output.splitlines()[-10:]))
        raise SystemExit(f"Failed at {stage}, see {log}")
    print(passed.group(), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", default="godot")
    parser.add_argument("--output", type=Path, required=True, help="new directory for logs and saves")
    parser.add_argument("--native-gl", action="store_true", help="use desktop OpenGL instead of headless")
    args = parser.parse_args()
    engine = shutil.which(args.engine)
    if not engine:
        parser.error(f"Godot not found at {args.engine}")
    root = args.output.resolve()
    if root.exists():
        parser.error("output already exists, choose a fresh directory")
    root.mkdir(parents=True)
    renderer = ["--headless"]
    if args.native_gl:
        renderer = ["--rendering-method", "gl_compatibility", "--resolution", "1280x720",
                    "--disable-vsync", "--position", "-32000,-32000"]
    command = [engine, *renderer, "--fixed-fps", "60", "--audio-driver", "Dummy",
               "--path", str(ROOT / "godot"), "--script", "res://scripts/world_camp_route_playback.gd", "--"]
    inputs = []
    for stage in STAGES:
        directory = root / stage
        run_stage(command, directory, stage, inputs)
        if stage != "camp_restore":
            inputs = checkpoint_args(directory, stage)


if __name__ == "__main__":
    main()

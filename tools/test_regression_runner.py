#!/usr/bin/env python3
"""Check portable completion contracts and CI error/timeout propagation."""
import os
import json
import io
from contextlib import redirect_stdout
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import run_godot_regressions as runner
from run_godot_regressions import suite_path, render_loop_args, DEFAULT_SUITES, NARRATIVE_SUITES, SUCCESS_MARKERS
import re
from run_godot_regressions import run_suites

ROOT = Path(__file__).resolve().parents[1]

class CompletionContractTests(unittest.TestCase):
    """Static suite contracts apply on every host, including Windows."""
    def test_unimported_assets_are_reported(self):
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            (root / 'art').mkdir(); (root / 'skip').mkdir(); (root / '.godot').mkdir()
            (root / 'art' / 'done.png').write_bytes(b''); (root / 'art' / 'done.png.import').write_text('', encoding="utf-8")
            (root / 'art' / 'fresh.png').write_bytes(b''); (root / 'art' / 'notes.json').write_text('{}', encoding="utf-8")
            (root / 'skip' / '.gdignore').write_text('', encoding="utf-8"); (root / 'skip' / 'raw.png').write_bytes(b'')
            (root / '.godot' / 'cache.png').write_bytes(b'')
            self.assertEqual(runner.unimported_assets(root), ['art/fresh.png'])

    def test_native_utf8_log_is_preserved_on_windows(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            scripts = root / 'godot/scripts'
            scripts.mkdir(parents=True)
            (scripts / 'enemy_combat_continuity_validation.gd').touch()
            logs = root / 'logs'
            logs.mkdir()
            text = '攻击衔接与音效正常\nENEMY_COMBAT_CONTINUITY checks=142 failures=0\n'
            def execute(command, **kwargs):
                # Native Godot emits UTF-8 bytes, independently of the locale
                # Python would otherwise use to read a Windows text file.
                kwargs['stdout'].buffer.write(text.encode('utf-8'))
                return subprocess.CompletedProcess(command, 0)
            captured = io.StringIO()
            with patch.object(runner, 'ROOT', root), patch.object(
                runner.subprocess, 'run', side_effect=execute
            ), redirect_stdout(captured):
                failures = run_suites('godot', ['enemy_combat_continuity'], None, logs, root, False, {})
            self.assertEqual(failures, [])
            self.assertIn('攻击衔接与音效正常', captured.getvalue())

    def test_suite_timeout_defaults_and_explicit_override_still_fail_on_timeout(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            scripts = root / 'godot/scripts'
            scripts.mkdir(parents=True)
            for suite in ('world_neighbor_gameplay', 'enemy_visibility'):
                (scripts / f'{suite}_validation.gd').touch()
            logs = root / 'logs'
            logs.mkdir()
            with patch.object(runner, 'ROOT', root), patch.object(
                runner.subprocess, 'run', side_effect=subprocess.TimeoutExpired('godot', 1)
            ) as launch:
                failures = runner.run_suites('godot', ['world_neighbor_gameplay', 'enemy_visibility'],
                                             None, logs, root / 'scratch', False, {})
                self.assertEqual([call.kwargs['timeout'] for call in launch.call_args_list], [480, 180])
                self.assertEqual(failures, ['world_neighbor_gameplay: timeout after 480s',
                                            'enemy_visibility: timeout after 180s'])
                launch.reset_mock()
                failures = runner.run_suites('godot', ['world_neighbor_gameplay'],
                                             0.05, logs, root / 'scratch', False, {})
                self.assertEqual(launch.call_args.kwargs['timeout'], 0.05)
                self.assertEqual(failures, ['world_neighbor_gameplay: timeout after 0.05s'])

    def test_audio_completion_cannot_hide_exit_leaks(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            scripts = root / 'godot/scripts'
            scripts.mkdir(parents=True)
            (scripts / 'audio_construction_validation.gd').touch()
            logs = root / 'logs'
            logs.mkdir()
            for warning in ['', 'WARNING: ObjectDB instances leaked at exit',
                            'ERROR: 2 resources still in use',
                            'Leaked instance: AudioStreamOggVorbis',
                            'A function exited without its completion']:
                def execute(command, **kwargs):
                    kwargs['stdout'].write('AUDIO_CONSTRUCTION checks=200 failures=0\n' + warning)
                    return subprocess.CompletedProcess(command, 0)
                with self.subTest(warning=warning), patch.object(runner, 'ROOT', root), patch.object(
                    runner.subprocess, 'run', side_effect=execute
                ):
                    failures = run_suites('godot', ['audio_construction'], None, logs, root, False, {})
                    self.assertEqual(bool(failures), bool(warning))

    def test_slow_streaming_suites_have_measured_headroom(self):
        # Each override names a real default suite (a typo would silently keep 180s)
        # and leaves at least twice the slowest passing CI duration measured.
        measured = {'world_route_walk': 175, 'world_passage': 167, 'world_async_loading': 141,
                    'world_neighbor_gameplay_live': 130, 'world_neighbor_gameplay': 150}
        defaults = set(runner.DEFAULT_SUITES)
        for suite, seconds in runner.SUITE_TIMEOUTS.items():
            self.assertIn(suite, defaults)
            self.assertGreater(seconds, runner.DEFAULT_TIMEOUT)
        for suite, seconds in measured.items():
            self.assertGreaterEqual(runner.SUITE_TIMEOUTS.get(suite, runner.DEFAULT_TIMEOUT), 2 * seconds, suite)

    def test_default_suites_all_have_compilable_completion_contracts(self):
        all_suites = DEFAULT_SUITES + NARRATIVE_SUITES
        combat_additions = {
            'character_motion_v8', 'enemy_hit_feedback', 'enemy_motion_transitions',
            'player_projectile_contact', 'player_effect_lifecycle', 'enemy_wave_sweep',
            'player_attack_window', 'enemy_attack_motion', 'grapple_path',
            'damage_receipt', 'beam_channel', 'radial_tool_contact', 'directional_deflection',
            'player_basic_attack_vfx', 'dialog_viewport_fit',
            'player_idle_motion', 'item_art_prewarm', 'npc_dialogue_motion', 'npc_conversation_voice',
            'spatial_ambience', 'spatial_ambience_world',
            'room_ambience', 'room_ambience_world',
            'dialog_dpad_focus',
            'reading_scroll',
            'loadout_gamepad_restore',
            'boss_move_matrix',
            'boss_move_matrix_late',
            'enemy_move_matrix',
            'enemy_move_matrix_mid',
            'enemy_move_matrix_late',
            'enemy_move_matrix_elite',
            'enemy_search_facing', 'enemy_hover_return', 'enemy_unengaged_return',
            'interaction_reach',
            'ability_gate_signs',
            'parallax_layout',
            'combat_input_events',
            'page_type_scale',
            'enemy_hurtbox_fit',
            'ending_doors_beat',
            'region_beat_layers',
            'boss_behavior',
            'boss_heal_windows',
            'boss_heal_windows_late',
            'enemy_projectile_launch',
            'rest_point_safety',
            'player_action_sfx_sync',
            'fragile_gate_crack',
            'marrow_cell_entry',
            'hidden_drone',
            'hazard_readability', 'trap_free_world',
            'audio_construction',
            'settings_construction',
            'world_save_backup',
            'map_group_framing',
            'grounded_run',
            'interpolation_arrival',
            'six_region_route_redesign',
        }
        # Keep the audited baseline floor exact while counting explicitly
        # registered suites. Duplicate and marker checks reject missing suites
        # and invalid completion contracts.
        # One additional route-manifest process preserves the lower suite’s six crossings.
        self.assertEqual(len(all_suites), 192 + len(set(all_suites) & combat_additions))
        self.assertIn('world_boss_rush_cache', DEFAULT_SUITES)
        self.assertIn('enemy_move_matrix_elite', DEFAULT_SUITES)
        for suite in ('enemy_search_facing', 'enemy_hover_return', 'enemy_unengaged_return'):
            self.assertIn(suite, DEFAULT_SUITES)
        self.assertIn("ai_music_pack", DEFAULT_SUITES)
        self.assertIn("enemy_combat_continuity", DEFAULT_SUITES)
        self.assertIn("boss_combat_identity", DEFAULT_SUITES)
        self.assertIn("combat_motion_v7", DEFAULT_SUITES)
        self.assertIn("character_motion_v8", DEFAULT_SUITES)
        self.assertIn("shrine_return_world", DEFAULT_SUITES)
        self.assertIn("grounded_run", DEFAULT_SUITES)
        self.assertIn("achievements", DEFAULT_SUITES)
        self.assertIn("sparring_tool_acceptance", DEFAULT_SUITES)

        self.assertIn("legacy_travel_rewards", DEFAULT_SUITES)
        self.assertIn("application_close", DEFAULT_SUITES)
        self.assertIn("quiet_sole_traps", DEFAULT_SUITES)
        self.assertIn("wish_reward_atomic", DEFAULT_SUITES)
        self.assertIn("permanent_capacity", DEFAULT_SUITES)
        self.assertIn("boss_skill_art", DEFAULT_SUITES)
        self.assertIn("player_contact_art", DEFAULT_SUITES)
        self.assertIn("player_idle_motion", DEFAULT_SUITES)
        self.assertIn("npc_dialogue_motion", DEFAULT_SUITES)
        self.assertIn("player_ability_art", DEFAULT_SUITES)
        self.assertIn("player_dash_art", DEFAULT_SUITES)
        self.assertIn("player_hook_art", DEFAULT_SUITES)
        self.assertIn("player_hurt_art", DEFAULT_SUITES)
        self.assertIn("player_movement_art", DEFAULT_SUITES)
        self.assertIn("player_heal_art", DEFAULT_SUITES)
        self.assertIn("player_guard_art", DEFAULT_SUITES)
        self.assertIn("combat_visual_budget", DEFAULT_SUITES)
        self.assertIn("minor_enemy_skill_art", DEFAULT_SUITES)
        self.assertIn("skill_branches", DEFAULT_SUITES)
        self.assertIn("artisan_crafts", DEFAULT_SUITES)
        self.assertIn("survey_room_segments", DEFAULT_SUITES)
        self.assertIn("save_recovery", DEFAULT_SUITES)
        self.assertIn("death_cache_placement", DEFAULT_SUITES)
        self.assertIn("g02_respawn", DEFAULT_SUITES)
        self.assertIn("obsidian_road_clearance", DEFAULT_SUITES)
        self.assertIn("obsidian_dock_clearance", DEFAULT_SUITES)
        self.assertIn("crown_rain_slot", DEFAULT_SUITES)
        self.assertIn("crown_vault_door", DEFAULT_SUITES)
        self.assertIn("ending_aftermath", DEFAULT_SUITES)
        self.assertIn("settings_remap", DEFAULT_SUITES)
        self.assertIn("tool_practice", DEFAULT_SUITES)
        self.assertIn("shrine_exit_probe", DEFAULT_SUITES)
        self.assertIn("shrine_exit_routes", DEFAULT_SUITES)
        self.assertIn("hidden_routes", DEFAULT_SUITES)
        self.assertIn("expanded_character_motion", DEFAULT_SUITES)
        self.assertIn("enemy_ai_behavior", DEFAULT_SUITES)
        self.assertIn("enemy_tactical_roles", DEFAULT_SUITES)
        self.assertIn("character_art_prewarm", DEFAULT_SUITES)
        self.assertIn("item_art_prewarm", DEFAULT_SUITES)
        self.assertIn("texture_request_exit", DEFAULT_SUITES)
        self.assertIn("background_texture_contention", DEFAULT_SUITES)
        self.assertIn("enemy_atlas_integrity", DEFAULT_SUITES)
        self.assertIn("world_save_candidate", DEFAULT_SUITES)
        self.assertIn("map_player_pins", DEFAULT_SUITES)
        self.assertIn("world_startup_config_background", DEFAULT_SUITES)
        self.assertIn("world_catalog_background", DEFAULT_SUITES)
        self.assertIn("room_camera_stability", DEFAULT_SUITES)
        self.assertIn("player_layered_idle", DEFAULT_SUITES)
        self.assertIn("input_prompt", DEFAULT_SUITES)
        self.assertIn("ui_text_order", DEFAULT_SUITES)
        self.assertIn("settings_construction", DEFAULT_SUITES)
        self.assertIn("combat_resource_cycle", DEFAULT_SUITES)
        self.assertIn("world_gameplay_plan", DEFAULT_SUITES)
        self.assertIn("player_motion_continuity", DEFAULT_SUITES)
        self.assertIn("player_melee_feedback", DEFAULT_SUITES)
        self.assertIn("player_basic_attack_vfx", DEFAULT_SUITES)
        self.assertIn("spike_pogo", DEFAULT_SUITES)
        for suite in ["world_route_manifest_walk_lower", "world_route_manifest_walk_archive", "world_route_manifest_walk_upper", "world_route_manifest_integration"]:
            self.assertIn(suite, DEFAULT_SUITES)
        self.assertEqual(len(all_suites), len(set(all_suites)))
        # Dedicated contracts run these suites only when their inputs change.
        contract_suites = {'enemy_frame_fit', 'enemy_wing_flap', 'ability_ledges', 'ability_routes', 'ability_routes_world', 'difficulty_tiers'}
        ledge_contract = (ROOT / '.github/contracts/ability-ledges.yml').read_text(encoding='utf-8')
        self.assertIn('--suite ability_ledges', ledge_contract)
        self.assertIn('godot/scripts/ability_ledges_validation.gd', ledge_contract)
        self.assertTrue(contract_suites.isdisjoint(all_suites))
        self.assertEqual(set(all_suites) | contract_suites, set(SUCCESS_MARKERS))
        for marker in SUCCESS_MARKERS.values():
            self.assertTrue(marker.startswith('^') and marker.endswith('$'))
            re.compile(marker)


    def test_room_camera_marker_requires_updated_complete_scope(self):
        marker = runner.SUCCESS_MARKERS['room_camera_stability']
        self.assertRegex('ROOM_CAMERA_STABILITY checks=266 failures=0 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=265 failures=0 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=266 failures=0 player_integration=false metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=266 failures=1 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=249 failures=0 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=102 failures=0 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=98 failures=0 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=86 failures=0 player_integration=true metrics={}', marker)
        self.assertNotRegex('ROOM_CAMERA_STABILITY checks=78 failures=0 player_integration=true metrics={}', marker)

@unittest.skipIf(os.name == 'nt', 'executable shebang fixtures run on Linux/macOS CI')
class RunnerTests(unittest.TestCase):
    def run_engine(self, body, suite='enemy_visibility', timeout='2', missing_display=False):
        with tempfile.TemporaryDirectory() as directory:
            engine = Path(directory) / 'fake-godot'
            engine.write_text('#!' + sys.executable + '\n' + body, encoding="utf-8")
            engine.chmod(0o755)
            renderer = ['--software-gl'] if missing_display else []
            env = dict(os.environ, PATH=directory) if missing_display else None
            return subprocess.run([sys.executable, str(ROOT / 'tools/run_godot_regressions.py'), '--engine', str(engine), '--suite', suite, '--timeout', timeout, *renderer], env=env, text=True, capture_output=True, timeout=10)

    def test_nonzero_exit_propagates(self):
        result = self.run_engine('raise SystemExit(7)\n')
        self.assertEqual(result.returncode, 1)
        self.assertIn('exit=7', result.stdout)

    def test_script_error_with_zero_exit_propagates(self):
        result = self.run_engine('print("SCRIPT ERROR: fixture parse failure")\n')
        self.assertEqual(result.returncode, 1)
        self.assertIn('engine_errors=1', result.stdout)

    def test_colored_script_error_with_success_marker_fails(self):
        result = self.run_engine('print("\\x1b[31mSCRIPT ERROR: colored failure\\x1b[0m")\nprint("ENEMY_VISIBILITY_VALIDATION checks=1 failures=0")\n')
        self.assertEqual(result.returncode, 1)
        self.assertIn('engine_errors=1 completion_marker=True', result.stdout)

    def test_colored_engine_error_with_success_marker_fails(self):
        result = self.run_engine('print("\\x1b[1;31mERROR: colored resource failure\\x1b[0m")\nprint("ENEMY_VISIBILITY_VALIDATION checks=1 failures=0")\n')
        self.assertEqual(result.returncode, 1)
        self.assertIn('engine_errors=1 completion_marker=True', result.stdout)

    def test_shared_memory_error_with_hidden_routes_success_still_fails(self):
        result = self.run_engine('print("ERROR: Unhandled XServer error: BadShmSeg (invalid shared segment parameter)")\nprint("HIDDEN_ROUTES checks=266 failures=0")\n', suite='hidden_routes')
        self.assertEqual(result.returncode, 1)
        self.assertIn('engine_errors=1 completion_marker=True', result.stdout)

    def test_colored_success_marker_is_success(self):
        result = self.run_engine('print("\\x1b[32mENEMY_VISIBILITY_VALIDATION checks=1 failures=0\\x1b[0m")\n')
        self.assertEqual(result.returncode, 0)

    def test_missing_suite_never_reports_success(self):
        result = self.run_engine('print("PASS")\n', suite='missing_fixture')
        self.assertEqual(result.returncode, 1)
        self.assertIn('missing validation script', result.stdout)

    def test_timeout_propagates(self):
        result = self.run_engine('import time\ntime.sleep(2)\n', timeout='0.05')
        self.assertEqual(result.returncode, 1)
        self.assertIn('timeout after', result.stdout)

    def test_success_is_success(self):
        result = self.run_engine('print("ENEMY_VISIBILITY_VALIDATION checks=1 failures=0")\n')
        self.assertEqual(result.returncode, 0)

    def test_audio_suites_use_wall_clock_with_both_renderers(self):
        # Real audio mixing and reservation expiry do not follow the accelerated
        # simulation clock. Check the actual child command used by both paths.
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + 'assert "--fixed-fps" not in sys.argv, "audio needs wall-clock timing"\n'
                + 'print("AUDIO RETIREMENT PASS: fixture, failures=0")\n'
                + 'print("PLAYER_ACTION_SFX_SYNC_PASS checks=17")\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            for suite in ['audio_retirement', 'player_action_sfx_sync']:
                for real_gl in [False, True]:
                    with self.subTest(suite=suite, real_gl=real_gl):
                        failures = run_suites(str(engine), [suite], 2,
                                              logs, root / 'scratch', real_gl, {})
                        self.assertEqual(failures, [])

    def test_zero_exit_without_completion_is_failure(self):
        result = self.run_engine('print("PASS: first assertion only")\n')
        self.assertEqual(result.returncode, 1)
        self.assertIn('completion_marker=False', result.stdout)

    def test_different_suite_marker_is_not_completion(self):
        result = self.run_engine('print("WORLD_MAP checks=1 failures=0")\n')
        self.assertEqual(result.returncode, 1)
        self.assertIn('completion_marker=False', result.stdout)

    def test_workshop_groups_require_full_room_and_restart_counts(self):
        for suffix, count in [('one', 10), ('two', 9)]:
            suite = 'world_workshop_group_' + suffix
            prefix = 'WORLD_WORKSHOP_GROUP_' + suffix.upper()
            marker = f'{prefix} checks=400 failures=0 rooms={count} disk_restarts={count} enemy_removal=true fixture_positioning=true elapsed_ms=1234'
            with self.subTest(suite=suite, terminal='complete'):
                self.assertEqual(self.run_engine(f'print({marker!r})\n', suite=suite).returncode, 0)
            for partial in [
                'WORKSHOP_ACTION_PASS upgrade_thread_dash_1_action_gate',
                marker.replace(f'rooms={count}', f'rooms={count-1}'),
                marker.replace(f'disk_restarts={count}', f'disk_restarts={count-1}'),
                marker.replace('failures=0', 'failures=1'),
            ]:
                with self.subTest(suite=suite, terminal=partial):
                    result = self.run_engine(f'print({partial!r})\n', suite=suite)
                    self.assertEqual(result.returncode, 1)
                    self.assertIn('completion_marker=False', result.stdout)

    def test_workshop_group_success_never_masks_engine_errors(self):
        for suffix, count in [('one', 10), ('two', 9)]:
            marker = f'WORLD_WORKSHOP_GROUP_{suffix.upper()} checks=400 failures=0 rooms={count} disk_restarts={count} enemy_removal=true fixture_positioning=true elapsed_ms=1234'
            result = self.run_engine(f'print({marker!r})\nprint("\\x1b[31mERROR: workshop fixture failure\\x1b[0m")\n', suite='world_workshop_group_' + suffix)
            self.assertEqual(result.returncode, 1)
            self.assertIn('engine_errors=1 completion_marker=True', result.stdout)

    def test_workshop_groups_keep_real_gl_fixed_clock_and_explicit_capture_mode(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            captured = root / 'args'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + 'print("WORLD_WORKSHOP_GROUP_ONE checks=400 failures=0 rooms=10 disk_restarts=10 enemy_removal=true fixture_positioning=true elapsed_ms=1234")\n'
                + 'print("WORLD_WORKSHOP_GROUP_TWO checks=400 failures=0 rooms=9 disk_restarts=9 enemy_removal=true fixture_positioning=true elapsed_ms=1234")\n'
                + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            for suite in ['world_workshop_group_one', 'world_workshop_group_two']:
                self.assertIn(suite, DEFAULT_SUITES)
                failures = run_suites(str(engine), [suite], 2, logs, root / 'scratch', True, {'DISPLAY': 'test-display', 'LIBGL_ALWAYS_SOFTWARE': '1'})
                self.assertEqual(failures, [])
                args = captured.read_text(encoding="utf-8").splitlines()
                self.assertIn('--disable-render-loop', args)
                self.assertEqual(args[args.index('--fixed-fps') + 1], '60')
                self.assertEqual(args[args.index('--rendering-method') + 1], 'gl_compatibility')
                self.assertIn('--verbose', args)
                self.assertNotIn('--headless', args)

    def test_manifest_walk_completion_requires_every_crossing(self):
        for suite, marker, incomplete in [
            ('world_route_manifest_walk_lower', 'WORLD_ROUTE_MANIFEST_WALK_LOWER', 3),
            ('world_route_manifest_walk_archive', 'WORLD_ROUTE_MANIFEST_WALK_ARCHIVE', 1),
            ('world_route_manifest_walk_upper', 'WORLD_ROUTE_MANIFEST_WALK_UPPER', 3),
        ]:
            with self.subTest(suite=suite):
                result = self.run_engine(
                    f'print("{marker} checks=1 failures=0 physical_crossings={incomplete}")\n',
                    suite=suite,
                )
                self.assertEqual(result.returncode, 1)
                self.assertIn('completion_marker=False', result.stdout)

    def test_lower_manifest_split_retains_exact_routes_in_both_ci_entries(self):
        expected = {
            'world_route_manifest_walk_lower': ['moss_rain_drainpipe', 'rain_archive_conduit'],
            'world_route_manifest_walk_archive': ['archive_obsidian_gallery'],
        }
        contract = (ROOT / '.github/contracts/route-manifest-integration.yml').read_text(encoding='utf-8')
        for suite, routes in expected.items():
            with self.subTest(suite=suite):
                script = (ROOT / 'godot/scripts' / f'{suite}_validation.gd').read_text(encoding='utf-8')
                self.assertIn(f'    return {json.dumps(routes)}\n', script)
                self.assertEqual(DEFAULT_SUITES.count(suite), 1)
                self.assertIn(f'--suite {suite}', contract)

    def test_manifest_walks_keep_drawing_and_fixed_simulation_clock(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            captured = root / 'args'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + 'print("WORLD_ROUTE_MANIFEST_WALK_LOWER checks=1 failures=0 physical_crossings=4")\n'
                + 'print("WORLD_ROUTE_MANIFEST_WALK_ARCHIVE checks=1 failures=0 physical_crossings=2")\n'
                + 'print("WORLD_ROUTE_MANIFEST_WALK_UPPER checks=1 failures=0 physical_crossings=4")\n'
                + 'print("PLAYER_MOTION_CONTINUITY checks=1 failures=0")\n'
                + 'print("PLAYER_MELEE_FEEDBACK_PASS checks=1 hardware=simulated physical_feel=unverified")\n'
                + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            for suite in ['world_route_manifest_walk_lower', 'world_route_manifest_walk_archive', 'world_route_manifest_walk_upper', 'player_motion_continuity', 'player_melee_feedback']:
                with self.subTest(suite=suite):
                    failures = run_suites(str(engine), [suite], 2, logs, root / 'scratch', True,
                                          {'DISPLAY': 'test-display', 'LIBGL_ALWAYS_SOFTWARE': '1'})
                    self.assertEqual(failures, [])
                    arguments = captured.read_text(encoding="utf-8").splitlines()
                    self.assertNotIn('--disable-render-loop', arguments)
                    self.assertIn('--fixed-fps', arguments)
                    self.assertEqual(arguments[arguments.index('--fixed-fps') + 1], '60')

    def test_motion_and_feedback_markers_do_not_overclaim_acceptance(self):
        for suite, marker in [
            ('player_motion_continuity', 'PLAYER_MOTION_CONTINUITY checks=1 failures=1'),
            ('player_melee_feedback', 'PLAYER_MELEE_FEEDBACK_PASS checks=1 hardware=physical physical_feel=verified'),
        ]:
            with self.subTest(suite=suite):
                result = self.run_engine(f'print({marker!r})\n', suite=suite)
                self.assertEqual(result.returncode, 1)
                self.assertIn('completion_marker=False', result.stdout)

    def test_room_camera_requires_complete_real_player_integration(self):
        for marker in [
            'ROOM_CAMERA_STABILITY checks=63 failures=0 player_integration=false metrics={}',
            'ROOM_CAMERA_STABILITY checks=266 failures=0 player_integration=false metrics={}',
            'ROOM_CAMERA_STABILITY checks=265 failures=0 player_integration=true metrics={}',
            'ROOM_CAMERA_STABILITY checks=265 failures=0 player_integration=false metrics={}',
            'ROOM_CAMERA_STABILITY checks=249 failures=0 player_integration=true metrics={}',
            'ROOM_CAMERA_STABILITY checks=102 failures=0 player_integration=true metrics={}',
            'ROOM_CAMERA_STABILITY checks=86 failures=0 player_integration=true metrics={}',
            'ROOM_CAMERA_STABILITY checks=266 failures=1 player_integration=true metrics={}',
            'ROOM_CAMERA_STABILITY checks=265 failures=1 player_integration=true metrics={}',
        ]:
            with self.subTest(marker=marker):
                result = self.run_engine(f'print({marker!r})\n', suite='room_camera_stability')
                self.assertEqual(result.returncode, 1)
                self.assertIn('completion_marker=False', result.stdout)

    def test_room_camera_keeps_drawing_fixed_clock_and_player_flag(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            captured = root / 'args'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + 'print("ROOM_CAMERA_STABILITY checks=266 failures=0 player_integration=true metrics={}")\n'
                + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            failures = run_suites(str(engine), ['room_camera_stability'], 2, logs, root / 'scratch', True,
                                  {'DISPLAY': 'test-display', 'LIBGL_ALWAYS_SOFTWARE': '1'})
            self.assertEqual(failures, [])
            arguments = captured.read_text(encoding="utf-8").splitlines()
            self.assertEqual(arguments[-2:], ['--', '--player'])
            self.assertNotIn('--disable-render-loop', arguments)
            self.assertEqual(arguments[arguments.index('--fixed-fps') + 1], '60')
            self.assertEqual(arguments[arguments.index('--rendering-method') + 1], 'gl_compatibility')

    def test_crown_jump_fixtures_run_on_the_fixed_simulation_clock(self):
        # Both fixtures replay frame-stepped jumps; a loaded CI host must not
        # change the simulated arc (a double jump fell short of the shelf).
        markers = {'crown_rain_slot': 'CROWN_RAIN_SLOT checks=12 failures=0',
                   'crown_vault_door': 'CROWN_VAULT_DOOR checks=12 failures=0'}
        for suite, marker in markers.items():
            with self.subTest(suite=suite), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                engine = root / 'fake-godot'
                captured = root / 'args'
                engine.write_text(
                    '#!' + sys.executable + '\nimport sys\n'
                    + f'print({marker!r})\n'
                    + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
                , encoding="utf-8")
                engine.chmod(0o755)
                logs = root / 'logs'
                logs.mkdir()
                run_suites(str(engine), [suite], 2, logs, root / 'scratch', False, {})
                arguments = captured.read_text(encoding="utf-8").splitlines()
                self.assertIn('--fixed-fps', arguments)
                self.assertEqual(arguments[arguments.index('--fixed-fps') + 1], '60')

    def test_layered_idle_rejects_headless_partial_or_missing_pixels(self):
        for marker in [
            'PLAYER_LAYERED_IDLE_VALIDATION checks=200 failures=0 real_gl=true pixels_complete=true',
            'PLAYER_LAYERED_IDLE_VALIDATION checks=214 failures=0 real_gl=false pixels_complete=true',
            'PLAYER_LAYERED_IDLE_VALIDATION checks=213 failures=0 real_gl=true pixels_complete=true',
            'PLAYER_LAYERED_IDLE_VALIDATION checks=212 failures=0 real_gl=true pixels_complete=true',
            'PLAYER_LAYERED_IDLE_VALIDATION checks=214 failures=1 real_gl=true pixels_complete=true',
            'PLAYER_LAYERED_IDLE_VALIDATION checks=214 failures=0 real_gl=true pixels_complete=false',
            'PLAYER_LAYERED_IDLE_VALIDATION checks=214 failures=0 real_gl=true',
        ]:
            with self.subTest(marker=marker):
                result = self.run_engine(f'print({marker!r})\n', suite='player_layered_idle')
                self.assertEqual(result.returncode, 1)
                self.assertIn('completion_marker=False', result.stdout)

    def test_layered_idle_keeps_real_gl_drawing_and_fixed_clock(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            captured = root / 'args'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + 'print("PLAYER_LAYERED_IDLE_VALIDATION checks=214 failures=0 real_gl=true pixels_complete=true")\n'
                + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            failures = run_suites(str(engine), ['player_layered_idle'], 2, logs, root / 'scratch', True,
                                  {'DISPLAY': 'test-display', 'LIBGL_ALWAYS_SOFTWARE': '1'})
            self.assertEqual(failures, [])
            arguments = captured.read_text(encoding="utf-8").splitlines()
            self.assertNotIn('--disable-render-loop', arguments)
            self.assertNotIn('--headless', arguments)
            self.assertEqual(arguments[arguments.index('--fixed-fps') + 1], '60')
            self.assertEqual(arguments[arguments.index('--rendering-method') + 1], 'gl_compatibility')

    def test_enemy_atlas_keeps_real_gl_drawing_fixed_clock_and_full_coverage(self):
        marker = 'ENEMY_ATLAS_INTEGRITY checks=3315 failures=0 static_frames=48 playbacks=8'
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            captured = root / 'args'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + f'print({marker!r})\n'
                + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            failures = run_suites(str(engine), ['enemy_atlas_integrity'], 2, logs, root / 'scratch', True,
                                  {'DISPLAY': 'test-display', 'LIBGL_ALWAYS_SOFTWARE': '1'})
            self.assertEqual(failures, [])
            arguments = captured.read_text(encoding="utf-8").splitlines()
            self.assertNotIn('--disable-render-loop', arguments)
            self.assertNotIn('--headless', arguments)
            self.assertEqual(arguments[arguments.index('--fixed-fps') + 1], '60')
            self.assertEqual(arguments[arguments.index('--rendering-method') + 1], 'gl_compatibility')
        for incomplete in [marker.replace('failures=0', 'failures=1'),
                           marker.replace('static_frames=48', 'static_frames=47'),
                           marker.replace('playbacks=8', 'playbacks=7'),
                           marker.replace('checks=3315', 'checks=0')]:
            with self.subTest(marker=incomplete):
                result = self.run_engine(f'print({incomplete!r})\n', suite='enemy_atlas_integrity')
                self.assertEqual(result.returncode, 1)
                self.assertIn('completion_marker=False', result.stdout)

    def test_only_lifecycle_pressure_suites_skip_real_gl_drawing(self):
        self.assertEqual(render_loop_args(True, 'world_neighbor_gameplay_stress'), ['--disable-render-loop'])
        self.assertEqual(render_loop_args(True, 'six_region_route_redesign'), ['--disable-render-loop'])
        self.assertEqual(render_loop_args(True, 'world_upgrade'), ['--disable-render-loop'])
        self.assertEqual(render_loop_args(True, 'world_streaming'), ['--disable-render-loop'])
        self.assertEqual(render_loop_args(False, 'world_streaming'), [])
        self.assertEqual(render_loop_args(True, 'world_material'), [])
        self.assertEqual(render_loop_args(True, 'world_neighbor_gameplay_live'), [])
        self.assertEqual(render_loop_args(True, 'world_neighbor_gameplay'), [])
        self.assertEqual(render_loop_args(True, 'world_route_manifest_walk_lower'), [])
        self.assertEqual(render_loop_args(True, 'world_route_manifest_walk_archive'), [])
        self.assertEqual(render_loop_args(True, 'world_route_manifest_walk_upper'), [])
        self.assertEqual(render_loop_args(True, 'world_route_manifest_integration'), [])
        self.assertEqual(render_loop_args(False, 'world_neighbor_gameplay_stress'), [])

    def test_only_non_visual_neighbor_stress_disables_render_loop(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            engine = root / 'fake-godot'
            captured = root / 'args'
            engine.write_text(
                '#!' + sys.executable + '\nimport sys\n'
                + 'print("WORLD_NEIGHBOR_GAMEPLAY_STRESS checks=1 failures=0")\n'
                + 'print("WORLD_NEIGHBOR_GAMEPLAY_LIVE checks=1 failures=0")\n'
                + f'open({str(captured)!r}, "w").write("\\n".join(sys.argv[1:]))\n'
            , encoding="utf-8")
            engine.chmod(0o755)
            logs = root / 'logs'
            logs.mkdir()
            for suite, should_disable in [
                ('world_neighbor_gameplay_stress', True),
                ('world_neighbor_gameplay_live', False),
            ]:
                with self.subTest(suite=suite):
                    captured.unlink(missing_ok=True)
                    failures = run_suites(
                        str(engine), [suite], 2, logs, root / 'scratch', True,
                        {'DISPLAY': 'test-display', 'LIBGL_ALWAYS_SOFTWARE': '1'},
                    )
                    self.assertEqual(failures, [])
                    args = captured.read_text(encoding="utf-8").splitlines()
                    self.assertIn('--rendering-method', args)
                    self.assertIn('gl_compatibility', args)
                    self.assertEqual('--disable-render-loop' in args, should_disable)

    def test_catalog_fault_fixture_restores_source_for_all_process_outcomes(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / 'godot/data/world_routes.json'
            source.parent.mkdir(parents=True)
            original = b'{"fixture": "original"}'
            script = root / 'godot/scripts/world_catalog_background_validation.gd'
            script.parent.mkdir(parents=True)
            script.write_text('fixture', encoding="utf-8")
            logs = root / 'logs'
            logs.mkdir()
            engine = root / 'fake-godot'
            cases = [
                ('print("WORLD CATALOG BACKGROUND PASS checks=1")', 2, 0),
                ('print("SCRIPT ERROR: fixture failure"); print("WORLD CATALOG BACKGROUND PASS checks=1")', 2, 1),
                ('raise RuntimeError("fixture failure")', 2, 1),
                ('import time; time.sleep(2)', 0.05, 1),
            ]
            for body, timeout, failure_count in cases:
                with self.subTest(body=body):
                    source.write_bytes(original)
                    stamps = (123000000001, 456000000002)
                    os.utime(source, ns=stamps)
                    engine.write_text('#!' + sys.executable + '\n'
                                      + f'open({str(source)!r}, "wb").write(b"changed")\n'
                                      + body + '\n', encoding="utf-8")
                    engine.chmod(0o755)
                    with patch.object(runner, 'ROOT', root):
                        failures = runner.run_suites(str(engine), ['world_catalog_background'],
                                                     timeout, logs, root / 'scratch', False, {})
                    self.assertEqual(len(failures), failure_count)
                    restored = source.stat()  # Inspect atime before reading again.
                    self.assertEqual((restored.st_atime_ns, restored.st_mtime_ns), stamps)
                    self.assertEqual(source.read_bytes(), original)
            source.write_bytes(original)
            os.utime(source, ns=stamps)
            def failed_launch(*args, **kwargs):
                source.write_bytes(b'changed before launch failure')
                raise OSError('fixture launch failure')
            with patch.object(runner, 'ROOT', root), patch.object(runner.subprocess, 'run', side_effect=failed_launch):
                with self.assertRaises(OSError):
                    runner.run_suites(str(engine), ['world_catalog_background'], 2, logs, root / 'scratch', False, {})
            restored = source.stat()
            self.assertEqual((restored.st_atime_ns, restored.st_mtime_ns), stamps)
            self.assertEqual(source.read_bytes(), original)

    def test_invalid_timeout_never_launches_engine(self):
        with tempfile.TemporaryDirectory() as directory:
            marker = Path(directory) / 'ran'
            engine = Path(directory) / 'fake-godot'
            engine.write_text('#!' + sys.executable + '\n'
                              + f'open({str(marker)!r}, "w").close()\n', encoding="utf-8")
            engine.chmod(0o755)
            for timeout in ('nan', 'inf', '-inf', '0', '-1'):
                with self.subTest(timeout=timeout):
                    result = subprocess.run(
                        [sys.executable, str(ROOT / 'tools/run_godot_regressions.py'),
                         '--engine', str(engine), '--suite', 'enemy_visibility',
                         '--timeout=' + timeout], text=True, capture_output=True, timeout=10)
                    self.assertEqual(result.returncode, 2)
                    self.assertIn('finite and positive', result.stderr)
                    self.assertNotIn('Traceback', result.stderr)
                    self.assertFalse(marker.exists())

    def test_invalid_suite_preflight_never_runs_earlier_valid_suite(self):
        with tempfile.TemporaryDirectory() as directory:
            marker = Path(directory) / 'ran'
            logs = Path(directory) / 'logs'
            engine = Path(directory) / 'fake-godot'
            engine.write_text('#!' + sys.executable + '\n'
                              + f'open({str(marker)!r}, "w").close()\n', encoding="utf-8")
            engine.chmod(0o755)
            for suite in ('../escape', 'tests/../../escape', '/absolute', 'Bad_Name', 'two words'):
                with self.subTest(suite=suite):
                    result = subprocess.run(
                        [sys.executable, str(ROOT / 'tools/run_godot_regressions.py'),
                         '--engine', str(engine), '--suite', 'enemy_visibility',
                         '--suite', suite, '--log-dir', str(logs)],
                        text=True, capture_output=True, timeout=10)
                    self.assertEqual(result.returncode, 2)
                    self.assertIn('invalid suite name', result.stderr)
                    self.assertNotIn('Traceback', result.stderr)
                    self.assertFalse(marker.exists())
                    self.assertFalse(logs.exists())

    def test_valid_narrative_suite_name_is_accepted(self):
        self.assertEqual(suite_path('tests/verify_world_narrative'),
                         'res://tests/verify_world_narrative.gd')

    def test_dialog_layout_uses_native_gl_without_automatic_rasterization(self):
        self.assertEqual(render_loop_args(True, 'dialog_viewport_fit'), ['--disable-render-loop'])
        self.assertEqual(render_loop_args(False, 'dialog_viewport_fit'), [])

    def test_missing_gl_display_never_falls_back(self):
        result = self.run_engine('print("FIXTURE_ENGINE_RAN")\n', missing_display=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('requires Xvfb', result.stderr)
        self.assertNotIn('FIXTURE_ENGINE_RAN', result.stdout)

    def test_python_tool_signal_is_failure(self):
        with tempfile.TemporaryDirectory() as directory:
            script = Path(directory) / 'terminated.py'
            script.write_text('import os, signal\nos.kill(os.getpid(), signal.SIGTERM)\n', encoding="utf-8")
            result = subprocess.run(['node', str(ROOT / 'tools/run_python_tool.mjs'), str(script)], text=True, capture_output=True, env=dict(os.environ, PYTHON=sys.executable), timeout=10)
            self.assertEqual(result.returncode, 1)
            self.assertIn('terminated by signal', result.stderr)

if __name__ == '__main__':
    unittest.main()

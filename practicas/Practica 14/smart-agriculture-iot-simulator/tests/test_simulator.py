import os
import signal
import subprocess
import sys
import tempfile
import threading
import unittest
from datetime import datetime, timezone

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

import validator  # noqa: E402
from config import Config  # noqa: E402
from data_writer import JsonlWriter  # noqa: E402
from simulator import Simulator  # noqa: E402

START = datetime(2026, 10, 30, 0, 0, tzinfo=timezone.utc)


def run_sim(out, **kw):
    cfg = Config(output_dir=out, start_time=START, **kw)
    w = JsonlWriter(out)
    sim = Simulator(cfg, w)
    sim.run()
    w.close()
    return sim, w


def rows(out, name):
    return validator.load(out)[name]


class SimulatorTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.out = self._tmp.name

    def tearDown(self):
        self._tmp.cleanup()

    def test_volume_and_validation(self):
        _, w = run_sim(self.out, random_seed=2, simulation_duration=400, time_step_s=600)
        self.assertGreaterEqual(w.total, 1000)
        self.assertEqual(validator.validate(self.out), [])

    def test_limited_mode_max_events(self):
        _, w = run_sim(self.out, max_events=100)
        self.assertGreaterEqual(w.total, 100)
        self.assertLess(w.total, 100 + 40)   # termina al acabar el ciclo en curso

    def test_seed_reproducible_but_ids_unique_across_runs(self):
        a, b = tempfile.mkdtemp(dir=self.out), tempfile.mkdtemp(dir=self.out)
        run_sim(a, random_seed=5, simulation_duration=50)
        run_sim(b, random_seed=5, simulation_duration=50)
        strip = lambda r: {k: v for k, v in r.items() if k != "event_id"}
        self.assertEqual([strip(r) for r in rows(a, "sensor_reading")],
                         [strip(r) for r in rows(b, "sensor_reading")])
        ids_a = {r["event_id"] for r in rows(a, "sensor_reading")}
        ids_b = {r["event_id"] for r in rows(b, "sensor_reading")}
        self.assertFalse(ids_a & ids_b)

    def test_append_does_not_overwrite(self):
        run_sim(self.out, simulation_duration=20)
        n1 = len(rows(self.out, "sensor_reading"))
        run_sim(self.out, simulation_duration=20)
        self.assertEqual(len(rows(self.out, "sensor_reading")), 2 * n1)

    def test_daily_cycle(self):
        run_sim(self.out, enable_anomalies=False, simulation_duration=700, time_step_s=1800)
        for r in rows(self.out, "weather_reading"):
            hour = int(r["timestamp"][11:13])
            if hour < 5 or hour >= 20:
                self.assertEqual(r["measurements"]["solar_radiation_w_m2"], 0.0)
        rad = [r["measurements"]["solar_radiation_w_m2"] for r in rows(self.out, "weather_reading")]
        self.assertGreater(max(rad), 500)

    def test_dry_soil_without_inputs_declines(self):
        cfg = Config(output_dir=self.out, start_time=START.replace(hour=10), enable_anomalies=False)
        sim = Simulator(cfg, JsonlWriter(self.out))
        self.addCleanup(sim.writer.close)
        st, irr = sim.states["P001"], sim.irrigation["P001"]
        st.moisture = 30.0
        w = {"solar_radiation_w_m2": 800.0, "wind_speed_ms": 3.0, "rainfall_mm": 0.0,
             "air_temperature_c": 28.0}
        before = st.moisture
        st.advance(w, 0.0, irr.nominal_flow, 10, cfg, sim.rng)
        self.assertLess(st.moisture, before)

    def test_irrigation_and_rain_raise_moisture(self):
        cfg = Config(output_dir=self.out, start_time=START)
        sim = Simulator(cfg, JsonlWriter(self.out))
        self.addCleanup(sim.writer.close)
        st, irr = sim.states["P001"], sim.irrigation["P001"]
        night = {"solar_radiation_w_m2": 0.0, "wind_speed_ms": 0.0, "rainfall_mm": 0.0,
                 "air_temperature_c": 15.0}
        st.moisture = 25.0
        st.advance(night, irr.nominal_flow, irr.nominal_flow, 10, cfg, sim.rng)
        self.assertGreater(st.moisture, 25.0)
        st.moisture = 25.0
        st.advance({**night, "rainfall_mm": 5.0}, 0.0, irr.nominal_flow, 10, cfg, sim.rng)
        self.assertGreater(st.moisture, 25.0)

    def test_irrigation_coherence(self):
        run_sim(self.out, random_seed=2, time_step_s=600)
        by_dev = {}
        for r in rows(self.out, "irrigation_event"):
            by_dev.setdefault(r["device_id"], []).append(r)
            if r["irrigation_status"] == "OFF" and r["valve_status"] == "CLOSED" and r["water_flow_l_min"] > 0:
                self.assertTrue(r["water_flow_l_min"] < 15)    # solo puede ser una fuga simulada
            if r["irrigation_status"] == "ON":
                self.assertEqual(r["valve_status"], "OPEN")
        for evs in by_dev.values():
            vols = [e["water_volume_l"] for e in evs]
            self.assertEqual(vols, sorted(vols))     # volumen acumulado no decrece
            for a, b in zip(evs, evs[1:]):           # Δvolumen = caudal * Δt (10 min)
                self.assertAlmostEqual(b["water_volume_l"] - a["water_volume_l"],
                                       a["water_flow_l_min"] * 10, delta=0.2)

    def test_all_alert_types_when_forced(self):
        run_sim(self.out, random_seed=1, simulation_duration=2000, time_step_s=600,
                p_sensor_failure=0.05, p_irrigation_failure=1.0, p_water_leak=0.05,
                heat_offset_max_c=5.0, evaporation_pct_per_h=4.0)
        codes = {a["alert_code"] for a in rows(self.out, "alert")}
        self.assertEqual(codes, {"LOW_SOIL_MOISTURE", "HIGH_TEMPERATURE", "IRRIGATION_FAILURE",
                                 "WATER_LEAK", "SENSOR_FAILURE"})
        self.assertEqual(validator.validate(self.out), [])

    def test_no_anomalies_flag(self):
        run_sim(self.out, enable_anomalies=False, simulation_duration=200)
        self.assertEqual(rows(self.out, "alert"), [])

    def test_graceful_stop_leaves_valid_files(self):
        proc = subprocess.Popen(
            [sys.executable, os.path.join(ROOT, "main.py"), "--continuous", "--interval", "0.05",
             "--output-dir", self.out], stdout=subprocess.DEVNULL)
        import time
        time.sleep(1.5)
        proc.send_signal(signal.SIGINT)
        self.assertEqual(proc.wait(timeout=10), 0)
        self.assertEqual(validator.validate(self.out), [])
        self.assertGreater(len(rows(self.out, "sensor_reading")), 0)


if __name__ == "__main__":
    unittest.main()

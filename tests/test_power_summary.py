import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location('power_summary', Path(__file__).resolve().parents[1] / 'scripts/summarize-power.py')
power = importlib.util.module_from_spec(spec)
spec.loader.exec_module(power)


class PowerSummaryTests(unittest.TestCase):
    def test_units_timezone_boundaries_and_duplicate_gpu(self):
        text = ''.join(
            f'*** Sampled system activity (Tue Nov 10 15:00:{second:02d} 2026 +0300) (1000ms elapsed) ***\n'
            'CPU Power: 500 mW\nGPU Power: 250 mW\nANE Power: 0 mW\n'
            'Combined Power (CPU + GPU + ANE): 750 mW\nGPU Power: 999 mW\n'
            for second in range(1, 25))
        window = {'utcFirstSample': '2026-11-10T12:00:00.100+00:00',
                  'utcLastSample': '2026-11-10T12:00:20.100+00:00'}
        result = power.summarize(dict(validResourceWindow=True, target50To60Met=True,
                                     baseline=window, active=window), power.read_samples(text))
        self.assertEqual(result['baseline']['samples'], 17)
        self.assertEqual(result['baseline']['averageWatts']['gpu'], 0.25)
        self.assertEqual(result['baseline']['averageWatts']['combined'], 0.75)
        self.assertEqual(result['observedActiveMinusBaselineWatts']['combined'], 0)

    def test_unknown_units_and_failed_runs_are_rejected(self):
        with self.assertRaises(ValueError):
            power.read_samples('*** Sampled system activity (Tue Nov 10 15:00:01 2026 +0300) (1000ms elapsed) ***\nCPU Power: 1 kW\n')
        with self.assertRaises(ValueError):
            power.summarize(dict(validResourceWindow=False, target50To60Met=True), [])
        with self.assertRaises(ValueError):
            power.summarize(dict(validResourceWindow=True, target50To60Met=False), [])

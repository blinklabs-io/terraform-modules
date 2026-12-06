import json
import subprocess
import unittest
from pathlib import Path


class UpgradePolicyTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        result = subprocess.run(
            ["terraform", "test", "-json", "-verbose", "-no-color"],
            cwd=Path(__file__).resolve().parents[1],
            capture_output=True,
            text=True,
        )
        if result.returncode:
            raise AssertionError(result.stdout + result.stderr)
        events = [json.loads(line) for line in result.stdout.splitlines()]
        plan = next(event["test_plan"] for event in events if event["type"] == "test_plan")
        cls.policies = {
            resource["index"]: resource["change"]["after"]["upgrade_settings"][0]
            for resource in plan["resource_changes"]
            if resource["type"] == "google_container_node_pool"
        }

    def test_default_surge(self):
        self.assertEqual(self.policies["default"], {
            "strategy": "SURGE", "max_surge": 1, "max_unavailable": 0,
            "blue_green_settings": [],
        })

    def test_custom_surge(self):
        self.assertEqual(self.policies["surge"], {
            "strategy": "SURGE", "max_surge": 3, "max_unavailable": 2,
            "blue_green_settings": [],
        })

    def test_blue_green_node_count(self):
        self.assertEqual(self.policies["blue"], {
            "strategy": "BLUE_GREEN",
            "blue_green_settings": [{
                "node_pool_soak_duration": "3600s",
                "standard_rollout_policy": [{
                    "batch_node_count": 1, "batch_soak_duration": "0s",
                }],
            }],
        })

    def test_blue_green_percentage(self):
        self.assertEqual(self.policies["percentage"], {
            "strategy": "BLUE_GREEN",
            "blue_green_settings": [{
                "node_pool_soak_duration": "600s",
                "standard_rollout_policy": [{
                    "batch_percentage": 0.5, "batch_soak_duration": "30s",
                }],
            }],
        })

    def test_zero_batch_count(self):
        self.assertEqual(self.policies["manual_count"]["strategy"], "BLUE_GREEN")
        policy = self.policies["manual_count"]["blue_green_settings"][0]
        self.assertEqual(policy["standard_rollout_policy"][0]["batch_node_count"], 0)

    def test_zero_batch_percentage(self):
        self.assertEqual(self.policies["manual_percentage"]["strategy"], "BLUE_GREEN")
        policy = self.policies["manual_percentage"]["blue_green_settings"][0]
        self.assertEqual(policy["standard_rollout_policy"][0]["batch_percentage"], 0)

import unittest

from monopoly_integration import MonopolyDiceInterface


class FakeGameEngine:
    def __init__(self):
        self.moves = []

    def move_player(self, movement):
        self.moves.append(movement)
        return {"position_delta": movement}


class MonopolyDiceInterfaceTest(unittest.TestCase):
    def test_two_dice_sum(self):
        engine = FakeGameEngine()
        result = MonopolyDiceInterface(engine).submit({
            "status": "success", "dice_1": 5, "dice_2": 3
        })
        self.assertEqual(result["movement"], 8)
        self.assertEqual(engine.moves, [8])

    def test_reject_uncertain_result(self):
        result = MonopolyDiceInterface().submit({"status": "uncertain"})
        self.assertEqual(result["status"], "rejected")
        self.assertIsNone(result["movement"])

    def test_extreme_valid_values(self):
        interface = MonopolyDiceInterface()
        one_one = interface.submit({"status": "success", "dice_1": 1, "dice_2": 1})
        five_six = interface.submit({"status": "success", "dice_1": 5, "dice_2": 6})
        self.assertEqual(one_one["movement"], 2)
        self.assertEqual(five_six["movement"], 11)


if __name__ == "__main__":
    unittest.main()

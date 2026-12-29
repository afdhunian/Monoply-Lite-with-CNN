import argparse
import json
import sys


class MonopolyDiceInterface:
    def __init__(self, game_engine=None):
        self.game_engine = game_engine

    def submit(self, inference_result):
        if not isinstance(inference_result, dict):
            raise ValueError("Hasil inference harus berupa dictionary")
        if inference_result.get("status") != "success":
            return {
                "status": "rejected",
                "reason": inference_result.get("status", "unknown"),
                "movement": None,
            }

        dice_1 = inference_result.get("dice_1")
        dice_2 = inference_result.get("dice_2")
        if dice_1 not in range(1, 7) or dice_2 not in range(1, 7):
            raise ValueError("Nilai dadu harus berada di rentang 1-6")

        movement = dice_1 + dice_2
        engine_result = None
        if self.game_engine is not None:
            engine_result = self.game_engine.move_player(movement)

        return {
            "status": "accepted",
            "dice_1": dice_1,
            "dice_2": dice_2,
            "movement": movement,
            "engine_result": engine_result,
        }


def main():
    parser = argparse.ArgumentParser(description="Konversi hasil dua dadu ke input gerakan Monopoly")
    parser.add_argument("--dice-1", type=int, required=True)
    parser.add_argument("--dice-2", type=int, required=True)
    args = parser.parse_args()

    if args.dice_1 not in range(1, 7) or args.dice_2 not in range(1, 7):
        print(json.dumps({"status": "error", "error": "Nilai dadu harus 1-6"}))
        return 1

    result = MonopolyDiceInterface().submit({
        "status": "success",
        "dice_1": args.dice_1,
        "dice_2": args.dice_2,
    })
    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())

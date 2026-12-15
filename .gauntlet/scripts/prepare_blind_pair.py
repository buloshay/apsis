#!/usr/bin/env python3
"""
Prepares a blind A/B comparison pair with all identifying names and metadata stripped.
Randomly maps --ours and --bar to option_A.png and option_B.png inside --out-dir,
and writes .manifest.json strictly for the orchestrator (never shown to critics).
"""
import argparse
import json
import os
import random
import subprocess

def strip_copy(src: str, dst: str):
    subprocess.run(["sips", "-s", "format", "png", src, "--out", dst], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--ours", required=True)
    parser.add_argument("--bar", required=True)
    parser.add_argument("--out-dir", required=True)
    parser.add_argument("--piece", required=True)
    parser.add_argument("--round", type=int, default=1)
    args = parser.parse_args()

    os.makedirs(args.out_dir, exist_ok=True)
    opt_a = os.path.join(args.out_dir, "option_A.png")
    opt_b = os.path.join(args.out_dir, "option_B.png")

    rng = random.SystemRandom()
    if rng.choice([True, False]):
        mapping = {"option_A": "ours", "option_B": "bar"}
        strip_copy(args.ours, opt_a)
        strip_copy(args.bar, opt_b)
    else:
        mapping = {"option_A": "bar", "option_B": "ours"}
        strip_copy(args.bar, opt_a)
        strip_copy(args.ours, opt_b)

    manifest = {
        "piece": args.piece,
        "round": args.round,
        "mapping": mapping,
        "ours_src": args.ours,
        "bar_src": args.bar,
    }
    with open(os.path.join(args.out_dir, ".manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)

    print(f"BLIND_A={opt_a}")
    print(f"BLIND_B={opt_b}")

if __name__ == "__main__":
    main()

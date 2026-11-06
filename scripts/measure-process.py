#!/usr/bin/env python3
"""Sample a local macOS process without attaching a debugger or reading frames."""
import argparse
import json
from pathlib import Path
import subprocess
import time


def cpu_seconds(value):
    days, clock = value.split("-", 1) if "-" in value else ("0", value)
    return int(days) * 86400 + sum(float(part) * 60 ** index
                                   for index, part in enumerate(reversed(clock.split(":"))))


def sample(pid):
    result = subprocess.run(
        ["/bin/ps", "-p", str(pid), "-o", "time=", "-o", "rss=", "-o", "lstart="],
        capture_output=True, text=True, check=False)
    if result.returncode != 0 or not result.stdout.strip():
        raise ProcessLookupError("Process exited or process-list access was denied.")
    cpu, rss, identity = result.stdout.strip().split(maxsplit=2)
    return time.monotonic(), cpu_seconds(cpu), int(rss), identity


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pid", type=int, required=True)
    parser.add_argument("--seconds", type=int, default=30)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    if args.pid <= 0 or not 1 <= args.seconds <= 3600:
        parser.error("Use a positive PID and 1–3600 seconds.")
    try:
        start, initial_cpu, initial_rss, identity = sample(args.pid)
        readings = [{"elapsed_seconds": 0.0, "rss_kib": initial_rss}]
        last_time, last_cpu = start, initial_cpu
        status = "completed"
        while time.monotonic() < start + args.seconds:
            time.sleep(min(1, max(0, start + args.seconds - time.monotonic())))
            try:
                current, cpu, rss, current_identity = sample(args.pid)
            except ProcessLookupError:
                status = "process_unavailable"
                break
            if current_identity != identity or cpu < last_cpu:
                status = "process_identity_changed"
                break
            readings.append({"elapsed_seconds": round(current - start, 3), "rss_kib": rss,
                             "cpu_percent_one_core": round((cpu - last_cpu) / (current - last_time) * 100, 3)})
            last_time, last_cpu = current, cpu
        elapsed = last_time - start
        report = {
            "pid": args.pid, "status": status, "sampled_seconds": round(elapsed, 3),
            "average_cpu_percent_one_core": round((last_cpu - initial_cpu) / elapsed * 100, 3) if elapsed else None,
            "initial_rss_kib": initial_rss, "last_rss_kib": readings[-1]["rss_kib"],
            "peak_sampled_rss_kib": max(row["rss_kib"] for row in readings),
            "limitations": "CPU: 100%=one core. RSS is not physical footprint. No GPU, media-engine, WindowServer or battery measurement.",
            "samples": readings
        }
        content = json.dumps(report, ensure_ascii=False, indent=2) + "\n"
        if args.output:
            args.output.parent.mkdir(parents=True, exist_ok=True)
            args.output.write_text(content)
        else:
            print(content, end="")
    except (ProcessLookupError, ValueError, OSError) as error:
        parser.exit(1, f"Measurement failed: {error}\n")


if __name__ == "__main__":
    main()

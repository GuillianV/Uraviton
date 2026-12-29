# Status line: shows quota use and saves it for the guard and the other accounts. Side effects: writes the usage file of the account.
import json
import os
import sys
import time

from outils import config


def build_label(name: str, window: dict[str, float]) -> str:
    reset = time.strftime("%d/%m %H:%M", time.localtime(window["resets_at"]))
    return f"{name} {window['used_percentage']:.0f} % (remise à zéro {reset})"


def main() -> None:
    limits = json.load(sys.stdin).get("rate_limits") or {}
    windows = {k: limits[k] for k in ("five_hour", "seven_day") if limits.get(k, {}).get("resets_at")}
    if not windows:
        print("quota : pas encore connu")
        return
    config.QUOTA_DIR.mkdir(parents=True, exist_ok=True)
    path = config.QUOTA_DIR / f"{config.get_account()}.json"
    temporary = path.with_suffix(f".{os.getpid()}.tmp")
    temporary.write_text(json.dumps(windows | {"written_at_s": time.time()}))
    temporary.replace(path)
    labels = {"five_hour": "5 h", "seven_day": "semaine"}
    print(f"{config.get_post()} | quota : " + " | ".join(build_label(labels[k], w) for k, w in windows.items()))


if __name__ == "__main__":
    main()

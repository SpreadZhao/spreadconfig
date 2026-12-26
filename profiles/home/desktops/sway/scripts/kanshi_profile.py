import json
import os
import shlex
import subprocess
from pathlib import Path


def matching_profiles(config, connected):
    profiles = {}
    depth = 0
    profile = None
    for line in config.read_text().splitlines():
        fields = shlex.split(line, comments=True)
        if not fields:
            continue
        match fields:
            case ["profile", name, "{"] if depth == 0:
                profile = name
                profiles[name] = []
            case ["output", connector, *_] if depth == 1 and profile is not None:
                profiles[profile].append(connector)
        if fields == ["}"]:
            depth -= 1
            if depth == 0:
                profile = None
        elif fields[-1] == "{":
            depth += 1

    # Fnott matches the selected label by prefix, so shorter prefixes must come first.
    return sorted(name for name, outputs in profiles.items() if sorted(outputs) == connected)


def main():
    config_dir = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    notify = ["notify-send", "--app-name=Kanshi"]
    try:
        outputs = json.loads(subprocess.check_output(["swaymsg", "-t", "get_outputs"]))
        connected = sorted(output["name"] for output in outputs)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        subprocess.run([*notify, "Could not query connected displays", str(error)])
        return
    try:
        profiles = matching_profiles(config_dir / "kanshi/config", connected)
    except (OSError, ValueError) as error:
        subprocess.run([*notify, "Could not read Kanshi profiles", str(error)])
        return
    if not profiles:
        subprocess.run([*notify, "No profile matches the connected displays", ", ".join(connected)])
        return

    actions = {str(i): name for i, name in enumerate(profiles)}
    options = [f"--action={key}={name}" for key, name in actions.items()]
    with subprocess.Popen(
        [*notify, "--print-id", "--expire-time=0", "--transient", *options,
         "Select a display profile"],
        stdout=subprocess.PIPE,
        text=True,
    ) as notification:
        notification_id = notification.stdout.readline().strip()
        if not notification_id.isdecimal() or int(notification_id) == 0:
            notification.terminate()
            return
        menu = subprocess.run(["fnottctl", "actions", notification_id])
        if menu.returncode:
            subprocess.run(["fnottctl", "dismiss", notification_id])
            notification.terminate()
            return
        selected = notification.stdout.readline().strip()

    if selected in actions:
        result = subprocess.run(
            ["kanshictl", "switch", actions[selected]], capture_output=True, text=True,
        )
        if result.returncode:
            subprocess.run([*notify, f"Could not apply {actions[selected]}", result.stderr.strip()])


if __name__ == "__main__":
    main()

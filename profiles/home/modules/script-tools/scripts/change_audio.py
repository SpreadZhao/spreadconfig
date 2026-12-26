#!/usr/bin/env python3
import subprocess


def devices(section):
    status = subprocess.check_output(["wpctl", "status"], text=True)
    lines = (line.lstrip(" │├└─").strip() for line in status.splitlines())
    for line in lines:
        if line == f"{section}:":
            break

    for line in lines:
        default = line.startswith("*")
        device_id, _, name = line.removeprefix("*").strip().partition(".")
        if not device_id.isdecimal():
            break
        name = name.partition("[vol:")[0].strip()
        label = f">> {device_id}: {name} - Default" if default else f"   {device_id}: {name}"
        yield device_id, label


def choose(prompt, labels):
    result = subprocess.run(
        ["fuzzel", "--dmenu", "--index", "--prompt", prompt],
        input="\n".join(labels) + "\n", text=True, stdout=subprocess.PIPE,
    )
    index = result.stdout.strip()
    if result.returncode == 0 and index.isdecimal() and int(index) < len(labels):
        return int(index)
    return None


def main():
    kind = choose("Choose Type: ", ["Sink (Output)", "Source (Input)"])
    if kind is None:
        return
    section = ("Sinks", "Sources")[kind]
    entries = list(devices(section))
    if entries:
        index = choose(f"Select {section[:-1]}: ", [label for _, label in entries])
        if index is not None:
            subprocess.run(["wpctl", "set-default", entries[index][0]], check=True)


if __name__ == "__main__":
    main()

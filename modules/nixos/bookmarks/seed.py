import json
import os
import sys
import tempfile
from datetime import UTC, datetime, timedelta
from itertools import count
from uuid import uuid4
from pathlib import Path


def read_bookmarks(source):
    data = json.loads(source.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or data.get("version") != 1 or not isinstance(data.get("bookmarks"), list):
        raise ValueError("Expected a version 1 bookmark list")
    for index, item in enumerate(data["bookmarks"], 1):
        if not isinstance(item, dict) or not all(
            isinstance(item.get(key), str) and item[key].strip() for key in ("title", "url")
        ):
            raise ValueError(f"Missing title or URL in bookmark {index}")
        for key in ("path", "description", "createdAt"):
            if key in item and not isinstance(item[key], str):
                raise ValueError(f"Invalid {key} in bookmark {index}")
        if "createdAt" in item:
            try:
                date = datetime.fromisoformat(item["createdAt"])
            except ValueError:
                raise ValueError(f"Invalid createdAt in bookmark {index}") from None
            if date.tzinfo is None:
                raise ValueError(f"Missing time zone in bookmark {index}")
            item["createdAt"] = date.astimezone(UTC).strftime("%Y-%m-%dT%H:%M:%S.%fZ")
        tags = item.get("tags", [])
        if not isinstance(tags, list) or not all(isinstance(tag, str) and tag for tag in tags):
            raise ValueError(f"Invalid tags in bookmark {index}")
    return data["bookmarks"]


def nyxt_bookmarks(items):
    def quote(value):
        return '"' + value.replace('\\', '\\\\').replace('"', '\\"') + '"'

    lines = ["("]
    for item in items:
        fields = [":url", quote(item["url"]), ":title", quote(item["title"])]
        if item.get("description"):
            fields.extend([":annotation", quote(item["description"])])
        if item.get("createdAt"):
            fields.extend([":date", quote(item["createdAt"])])
        if item.get("tags"):
            fields.extend([":tags", "(" + " ".join(map(quote, item["tags"])) + ")"])
        lines.append("(" + " ".join(fields) + ")")
    return "\n".join([*lines, ")\n"])


def chromium_bookmarks(items):
    ids = count(1)
    epoch = datetime(1601, 1, 1, tzinfo=UTC)
    now = datetime.now(UTC)

    def node(name, guid=None, created=None):
        date = datetime.fromisoformat(created) if created else now
        return {
            "id": str(next(ids)),
            "guid": guid or str(uuid4()),
            "name": name,
            "date_added": str((date - epoch) // timedelta(microseconds=1)),
        }

    def folder(name, guid=None):
        return dict(node(name, guid), type="folder", children=[], date_modified="0")

    roots = {
        "bookmark_bar": folder("Bookmarks bar", "0bc5d13f-2cba-5d74-951f-3f233fe6c908"),
        "other": folder("Other bookmarks", "82b081ec-3dd3-529c-8475-ab6c344590dd"),
        "synced": folder("Mobile bookmarks", "4cf2e351-0e85-532b-bb37-df045d8f8d0f"),
    }
    folders = {(): roots["bookmark_bar"]["children"]}
    for item in items:
        path = ()
        for part in filter(None, item.get("path", "").split("/")):
            child = (*path, part)
            if child not in folders:
                branch = folder(part)
                folders[path].append(branch)
                folders[child] = branch["children"]
            path = child
        link = node(item["title"], created=item.get("createdAt"))
        folders[path].append(dict(link, type="url", url=item["url"]))

    return json.dumps({"version": 1, "roots": roots}, ensure_ascii=False)


def seed(path, content):
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent) as tmp:
        tmp.write(content)
        tmp.flush()
        try:
            os.link(tmp.name, path)
        except FileExistsError:
            pass


def main(source, nyxt, profile):
    need_nyxt = not os.path.lexists(nyxt)
    need_chromium = not any(os.path.lexists(p) for p in (
        profile / "First Run", profile / "Local State", profile / "Default",
    ))
    if not (need_nyxt or need_chromium) or not source.is_file():
        return

    items = read_bookmarks(source)
    if need_nyxt:
        seed(nyxt, nyxt_bookmarks(items))
    if need_chromium:
        seed(profile / "Default" / "Bookmarks", chromium_bookmarks(items))


if __name__ == "__main__":
    main(*map(Path, sys.argv[1:]))

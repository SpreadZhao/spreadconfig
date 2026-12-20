"""Show unanswered questions and unread results across local Codex and Antigravity sessions."""
import json
import os
import re
import signal
import sqlite3
import subprocess
import threading
import time
import unicodedata
from collections import defaultdict
from contextlib import closing
from datetime import datetime
from pathlib import Path

DATA = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
REPLY = "send_user_message_question_reply"
QUESTION = "\uf059"
UNREAD = "\uf0e0"
QUESTION_COLOR = "@theme_yellow@"
UNREAD_COLOR = "@theme_blue@"
TITLE_COLOR = "@theme_bright_white@"
SEPARATOR_COLOR = "@theme_bright_dark@"
BODY_COLOR = "@theme_white@"
SEPARATOR = " │ "
TITLE_WIDTH = 30


def readonly(path):
    return closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True, timeout=0.5))


def replies(message):
    for part in message["content"]:
        text = part.get("text", "").strip()
        if not (text.startswith(f"<{REPLY}>") and text.endswith(f"</{REPLY}>")):
            continue
        try:
            data = json.loads(text.split(">", 1)[1].rsplit("<", 1)[0])
            for reply in data if isinstance(data, list) else [data]:
                value = reply["questionItemId"]
                if value.startswith("["):
                    tool, call, index = json.loads(value)
                    if tool == "request_user_input_async":
                        yield call, int(index)
                else:
                    yield value, 0
        except (KeyError, TypeError, ValueError, AttributeError):
            continue


def single_line(text):
    return " ".join("".join(c if c.isprintable() else " " for c in text).split())


def unread_body(db, tid, last_turn):
    # A later progress message can follow the result that triggered the read receipt.
    row = db.execute("""
        SELECT json_extract(i.item_json, '$.text'), json_extract(t.error_json, '$.message')
        FROM thread_turns t LEFT JOIN thread_items i
          ON i.thread_id=t.thread_id AND i.turn_id=t.turn_id
         AND i.item_id=t.final_agent_item_id AND i.item_type='agentMessage'
        WHERE t.thread_id=? AND t.turn_id=?
    """, (tid, last_turn)).fetchone()
    if row:
        for text in row:
            if text and (body := single_line(text)):
                return body
    return "未读消息暂无正文"


def pending(history):
    questions = defaultdict(dict)
    answered = defaultdict(set)
    with readonly(history) as db, readonly(history.with_name("state_5.sqlite")) as state:
        # Interrupted clients can leave older turns marked inProgress.
        for tid, raw in db.execute("""
            SELECT t.thread_id, i.item_json
            FROM thread_turns t CROSS JOIN thread_items i USING (thread_id, turn_id)
            WHERE t.status = 'inProgress'
              AND NOT EXISTS (
                  SELECT 1 FROM thread_turns newer
                  WHERE newer.thread_id = t.thread_id
                    AND newer.rollout_ordinal > t.rollout_ordinal
              )
              AND i.item_type IN ('userMessage', 'agentMessage')
            ORDER BY t.thread_id, i.rollout_ordinal
        """):
            item = json.loads(raw)
            if item["type"] == "userMessage":
                answered[tid].update(replies(item))
            elif item.get("delivery") == "async":
                for index, question in enumerate(item.get("questions") or []):
                    questions[tid][item["id"], index] = single_line(question["title"])

        for tid, title, first, last in state.execute("""
            SELECT t.id, coalesce(nullif(t.name,''),nullif(t.title,''),t.preview,''),
                   r.first_unread_turn, r.last_published_turn
            FROM threads t LEFT JOIN thread_read_receipts r ON r.thread_id=t.id
            WHERE t.archived=0
            ORDER BY t.updated_at DESC
        """):
            if tid not in questions and first is None:
                continue
            name = single_line(title) or tid
            for ref, body in questions.get(tid, {}).items():
                if ref not in answered[tid]:
                    yield QUESTION, name, body
            if first is not None:
                yield UNREAD, name, unread_body(db, tid, last or first)


def agy_questions(value):
    if isinstance(value, str):
        value = json.loads(value)
    return [single_line(q["question"]) for q in value
            if isinstance(q, dict) and isinstance(q.get("question"), str)]


def file_stamp(path):
    try:
        stat = path.stat()
        return stat.st_mtime_ns, stat.st_size
    except FileNotFoundError:
        return None


def agy_db_state(database):
    # agy 1.5 stores ask_question as a generic tool step (132). Only WAITING (9)
    # is actionable; PENDING (1), RUNNING (2), and GENERATING (8) mean work is
    # still in progress. The protobuf map entry holds a JSON array named "questions".
    wal = file_stamp(database.with_suffix(".db-wal"))
    uri = database.as_uri() + "?mode=ro"
    if not (wal and wal[1]):
        uri += "&immutable=1"
    questions = []
    with closing(sqlite3.connect(uri, uri=True, timeout=0.1)) as db:
        for raw, in db.execute("""
            SELECT step_payload FROM steps
            WHERE status=9 AND step_type IN (132,138) ORDER BY idx
        """):
            marker = b"\n\tquestions\x12"
            if not raw or marker not in raw:
                continue
            size = shift = 0
            data = raw.partition(marker)[2]
            for index, byte in enumerate(data[:5]):
                size |= (byte & 127) << shift
                if byte < 128:
                    questions.extend(agy_questions(data[index + 1:index + 1 + size].decode()))
                    break
                shift += 7
        active = db.execute(
            "SELECT 1 FROM steps WHERE status IN (1,2,8) LIMIT 1"
        ).fetchone() is not None
    return questions, active


def agy_tail(file):
    # Only the last planner message and its tool results can still need input.
    with file.open("rb") as stream:
        end = stream.seek(0, 2)
        size = 8192
        while end:
            start = max(0, end - size)
            stream.seek(start)
            lines = stream.read(end - start).splitlines()
            if start:
                lines = lines[1:]
            following = {}
            for line in reversed(lines):
                if not line.strip():
                    continue
                item = json.loads(line)
                kind = item.get("type")
                if kind in ("USER_INPUT", "ERROR_MESSAGE", "SYSTEM_MESSAGE"):
                    return None
                if kind != "PLANNER_RESPONSE":
                    following[item["step_index"]] = item.get("status")
                    continue
                if item.get("status") != "DONE":
                    return None
                calls = item.get("tool_calls") or []
                questions = []
                for index, call in enumerate(calls, item["step_index"] + 1):
                    if call.get("name") != "ask_question":
                        continue
                    if following.get(index) in (None, "WAITING", "RUNNING", "PENDING"):
                        questions.extend(agy_questions(call["args"]["questions"]))
                if questions:
                    return QUESTION, questions
                if not calls and item.get("content"):
                    timestamp = datetime.fromisoformat(item["created_at"]).timestamp()
                    return UNREAD, (timestamp, single_line(item["content"]))
                return None
            if not start:
                return None
            size *= 2


def visible_agy():
    panes = tmux("list-panes", "-a", "-F",
                 "#{session_attached} #{window_active} #{pane_active} #{pane_current_command} #{pane_title}")
    visible = set()
    for line in panes.splitlines():
        row = line.split(" ", 4)
        if len(row) == 5 and row[0] != "0" and row[1:4] == ["1", "1", "agy"]:
            visible.add(single_line(row[4]).removeprefix("● ").removeprefix("▶ "))
    return visible


class Agy:
    def __init__(self):
        self.started = time.time()
        self.cache = {}
        self.seen = {}

    def conversation(self, root, cid, title, visible, busy):
        file = root / "brain" / cid / ".system_generated/logs/transcript_full.jsonl"
        database = root / "conversations" / f"{cid}.db"
        annotation = root / "annotations" / f"{cid}.pbtxt"
        name = single_line(title) or cid[:8]
        meta = annotation.read_text() if annotation.is_file() else ""
        if re.search(r'\barchived\s*:\s*true\b', meta):
            return
        wal = database.with_suffix(".db-wal")
        stamp = tuple(file_stamp(f) for f in (file, database, wal))
        if self.cache.get(file, (None,))[0] != stamp:
            waiting = []
            active = False
            db_ok = True
            if stamp[1]:
                try:
                    waiting, active = agy_db_state(database)
                except (sqlite3.Error, ValueError):
                    # A transcript can already contain the question during a database update.
                    db_ok = False
                    active = True
            record = (QUESTION, waiting) if waiting else agy_tail(file)
            if db_ok:
                self.cache[file] = stamp, record, active
        else:
            _, record, active = self.cache[file]
        if not record:
            return
        kind, body = record
        if kind == QUESTION:
            for question in body:
                yield QUESTION, name, question
            return
        if busy or active:
            return
        timestamp, text = body
        marked = re.search(r'\bmarked_as_unread\s*:\s*true\b', meta)
        viewed = re.search(r'\blast_user_view_time\s*:?\s*\{\s*seconds\s*:\s*(\d+)', meta)
        if not marked:
            if name in visible or (viewed and int(viewed[1]) >= timestamp):
                self.seen[file] = timestamp
            if timestamp <= max(self.started, self.seen.get(file, 0)):
                return
        if text:
            yield UNREAD, name, text

    def rows(self):
        visible = visible_agy()
        for summary in DATA.glob("antigravity/profiles/*/antigravity-cli/conversation_summaries.db"):
            try:
                with readonly(summary) as db:
                    sessions = db.execute("""
                        SELECT conversation_id, title, status, not_fully_idle
                        FROM conversation_summaries
                        WHERE parent_conversation_id='' AND killed=0
                        ORDER BY last_modified_time DESC
                    """).fetchall()
            except sqlite3.Error:
                continue
            for cid, title, status, not_fully_idle in sessions:
                if not re.fullmatch(r"[0-9a-fA-F-]{36}", cid):
                    continue
                busy = bool(not_fully_idle) or status not in ("", "CASCADE_RUN_STATUS_IDLE")
                try:
                    yield from self.conversation(summary.parent, cid, title, visible, busy)
                except (OSError, ValueError, KeyError, TypeError, AttributeError, sqlite3.Error):
                    # The CLI can replace a transcript or update its last record mid-poll.
                    continue


def cells(char):
    if unicodedata.combining(char):
        return 0
    return 2 if unicodedata.east_asian_width(char) in "WF" else 1


def text_width(text):
    return sum(map(cells, text))


def clip(text, width):
    if width <= 0:
        return ""
    for i, char in enumerate(text):
        width -= cells(char)
        if width < 0:
            if width + cells(char) == 0:
                i -= 1
                while i > 0 and not cells(text[i]):
                    i -= 1
            return text[:i] + "…"
    return text


def format_row(index, icon, agent, title, body, width, index_width=1):
    prefix = f" {icon} [{agent}] {index:>{index_width}}. "
    available = max(1, width - text_width(prefix) - text_width(SEPARATOR))
    title_width = min(TITLE_WIDTH, max(1, available // 2))
    title = clip(title, title_width)
    title += " " * (title_width - text_width(title))
    body = clip(body, max(0, available - title_width))
    color = QUESTION_COLOR if icon == QUESTION else UNREAD_COLOR
    return f"#[fg={color}]{prefix}", title, body


def notifications(agy):
    rows = []
    for history in sorted(DATA.glob("codex/profiles/*/thread_history_1.sqlite")):
        try:
            rows.extend((icon, "C", title, body) for icon, title, body in pending(history))
        except (sqlite3.Error, ValueError, KeyError, TypeError):
            # A profile can be incomplete while the CLI initializes its databases.
            continue
    rows.extend((icon, "A", title, body) for icon, title, body in agy.rows())
    return [
        (index, *row)
        for index, row in enumerate(sorted(rows, key=lambda row: row[0] != QUESTION), 1)
    ]


# tmux supports five rows including the window list.
MAX_ROWS = 4
ORIGINAL = "@agent-notify-original"


def page(rows, offset):
    if len(rows) <= MAX_ROWS:
        return rows, 0
    fixed = sum(row[1] == QUESTION for row in rows)
    if fixed >= MAX_ROWS:
        fixed = 0
    rotating = rows[fixed:]
    size = MAX_ROWS - fixed
    offset %= len(rotating)
    return rows[:fixed] + (rotating + rotating)[offset:offset + size], offset + size


def tmux(*args):
    return subprocess.check_output(
        ["@tmux@", "-L", "default", *args], text=True, stderr=subprocess.DEVNULL
    ).rstrip("\n")


def sessions():
    try:
        output = tmux("list-sessions", "-F", f"#{{session_id}} #{{window_width}} #{{{ORIGINAL}}}")
    except subprocess.CalledProcessError:
        # The default server may have no sessions yet.
        return
    for line in output.splitlines():
        session, width, saved = line.split(" ", 2)
        yield session, int(width), saved


def original_options(session):
    options = {}
    status = tmux("show-options", "-qvt", session, "status")
    if status:
        options["status"] = status
    for line in tmux("show-options", "-qt", session, "status-format").splitlines():
        key = line.split(" ", 1)[0]
        options[key] = tmux("show-options", "-qvt", session, key)
    return options


def render(session, saved, lines):
    commands = []

    def option(key, value=None):
        if commands:
            commands.append(";")
        if value is None:
            commands.extend(["set-option", "-ut", session, key])
        else:
            if value.endswith(";"):
                value = value[:-1] + r"\;"
            commands.extend(["set-option", "-t", session, key, value])

    # Keep the original local overrides in tmux across service crashes.
    if not saved:
        saved = json.dumps(original_options(session))
        option(ORIGINAL, saved)
    original = json.loads(saved)
    option("status-format")
    if lines:
        bar = original.get("status-format[0]")
        if bar is None:
            bar = tmux("show-options", "-gv", "status-format[0]")
        for i, (prefix, title, body) in enumerate(lines):
            # Insert message text as data so it cannot run tmux format commands.
            title_key = f"@agent-notify-title-{i}"
            body_key = f"@agent-notify-body-{i}"
            option(title_key, title.replace("#", "##"))
            option(body_key, body.replace("#", "##"))
            option(
                f"status-format[{i}]",
                f"{prefix}#[fg={TITLE_COLOR},bold]#{{{title_key}}}"
                f"#[nobold,fg={SEPARATOR_COLOR}]{SEPARATOR}"
                f"#[fg={BODY_COLOR}]#{{{body_key}}}#[default]",
            )
        option(f"status-format[{len(lines)}]", bar)
        option("status", str(len(lines) + 1))
    else:
        option("status")
        for key, value in original.items():
            option(key, value)
        option(ORIGINAL)
    for i in range(len(lines), MAX_ROWS):
        option(f"@agent-notify-title-{i}")
        option(f"@agent-notify-body-{i}")
    tmux(*commands)


def update(sessions_info, rows, previous):
    current = {}
    index_width = len(str(max((row[0] for row in rows), default=1)))
    for session, width, saved in sessions_info:
        lines = [format_row(*row, width, index_width) for row in rows]
        if lines or saved:
            try:
                if not saved or lines != previous.get(session):
                    render(session, saved, lines)
            except subprocess.CalledProcessError:
                # A session can close between listing and rendering.
                continue
            if lines:
                current[session] = lines
    return current


def main():
    stopping = threading.Event()
    signal.signal(signal.SIGTERM, lambda *_: stopping.set())
    signal.signal(signal.SIGINT, lambda *_: stopping.set())
    agy = Agy()
    previous = {}
    offset = 0
    try:
        while not stopping.is_set():
            targets = list(sessions())
            if targets:
                try:
                    rows, offset = page(notifications(agy), offset)
                    previous = update(targets, rows, previous)
                except subprocess.CalledProcessError:
                    # The server can exit while checking which panes are visible.
                    pass
            stopping.wait(5)
    finally:
        update(sessions(), [], {})


if __name__ == "__main__":
    main()

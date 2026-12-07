"""Elapsed goal time from foreground tmux client activity."""
from dataclasses import dataclass
import json
from pathlib import Path
import tempfile


def write_text(path, contents):
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent,
                                     prefix=f".{path.name}.", delete=False) as stream:
        temporary = Path(stream.name)
        try:
            stream.write(contents)
            stream.close()
            if path.exists():
                temporary.chmod(path.stat().st_mode & 0o777)
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


@dataclass(frozen=True)
class Client:
    name: str
    goal: str | None
    activity: int


def foreground_client(rows, previous_client=None):
    clients = []
    for line in rows.splitlines():
        name, goal, activity, flags = line.split("\t")
        flags = set(flags.split(","))
        if "focused" in flags and not flags.intersection({"control-mode", "suspended", "read-only"}):
            clients.append(Client(name, goal or None, int(activity)))
    return max(clients, key=lambda client: (client.activity, client.name == previous_client), default=None)


class Timing:
    def __init__(self, data=None):
        self.data = data if data is not None else {"goals": {}}

    @classmethod
    def read(cls, path):
        try:
            return cls(json.loads(path.read_text(encoding="utf-8")))
        except FileNotFoundError:
            return cls()

    def save(self, path):
        write_text(path, json.dumps(self.data, ensure_ascii=False, separators=(",", ":")) + "\n")

    @property
    def active(self):
        return self.data.get("active")

    def record(self, goal):
        return self.data["goals"].setdefault(goal, {"intervals": []})

    def close(self, end):
        current = self.data.pop("active", None)
        if current and end > current["start"]:
            self.record(current["goal"])["intervals"].append([current["start"], end])

    def recover(self, idle):
        current = self.active
        if current:
            self.close(min(self.data.get("observed", current["start"]), current["activity"] + idle))
        self.data.pop("idle_goal", None)

    def advance(self, now, client, idle):
        self.data["observed"] = now
        self.data["idle_seconds"] = idle
        self.data.pop("idle_goal", None)
        current = self.active
        goal = client.goal if client else None
        activity = min(now, client.activity) if client else None
        same = current and goal == current["goal"] and client.name == current["client"]
        if current:
            expiry = current["activity"] + idle
            if same and current["activity"] < activity <= expiry:
                current["activity"] = activity
                self.record(goal)["last_worked"] = activity
                expiry = activity + idle
            if not same or now >= expiry:
                self.close(min(now, expiry))
        if not goal:
            return
        if now - activity >= idle:
            self.data["idle_goal"] = goal
        elif not self.active:
            record = self.record(goal)
            start = now
            if same and current["activity"] < activity:
                start = activity
            self.data["active"] = {"goal": goal, "client": client.name,
                                   "start": start, "activity": activity}
            record["last_worked"] = max(record.get("last_worked", 0), activity)

    def status(self, goal):
        if self.active and self.active["goal"] == goal:
            return "Working"
        if self.data.get("idle_goal") == goal:
            return "Paused · idle"
        return "Paused" if self.last_worked(goal) is not None else "Todo"

    def last_worked(self, goal):
        return self.data["goals"].get(goal, {}).get("last_worked")

    def spent(self, goal, now, idle):
        intervals = self.data["goals"].get(goal, {}).get("intervals", [])
        elapsed = sum(end - start for start, end in intervals)
        current = self.active
        if current and current["goal"] == goal:
            elapsed += max(0, min(now, current["activity"] + idle) - current["start"])
        return elapsed

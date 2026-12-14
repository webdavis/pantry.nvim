from __future__ import annotations

import json
import os
import socket
import time

from ansible.plugins.callback import CallbackBase

DOCUMENTATION = """
name: pantry
type: notification
short_description: Report plays, tasks and host results to pantry.nvim
description:
  - Sends one JSON line per play, task and host result to the socket that PANTRY_ANSIBLE_SOCKET names.
  - Does nothing when the variable is not set.
"""

GATHER = ("gather_facts", "ansible.builtin.gather_facts", "setup", "ansible.builtin.setup")
META = ("meta", "ansible.builtin.meta")


class CallbackModule(CallbackBase):
    CALLBACK_VERSION = 2.0
    CALLBACK_TYPE = "notification"
    CALLBACK_NAME = "pantry"
    CALLBACK_NEEDS_ENABLED = False

    def __init__(self):
        super().__init__()
        self._socket = None
        self._started = {}
        path = os.environ.get("PANTRY_ANSIBLE_SOCKET")
        if path:
            try:
                self._socket = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                self._socket.connect(path)
            except OSError:
                self._socket = None

    def _send(self, event):
        if self._socket is None:
            return
        try:
            self._socket.sendall((json.dumps(event, default=str) + "\n").encode())
        except OSError:
            self._socket = None

    def _counted(self, task):
        return task.action not in META and not (task.action in GATHER and task._role is None and task.implicit)

    def v2_playbook_on_start(self, playbook):
        self._send({"event": "start"})

    def v2_playbook_on_play_start(self, play):
        tasks = None
        try:
            tasks = sum(1 for block in play.compile() for task in block.get_tasks() if self._counted(task))
        except Exception:
            pass
        self._send({"event": "play", "name": play.get_name(), "tasks": tasks})

    def _task(self, task, handler):
        path, _, line = (task.get_path() or "").rpartition(":")
        self._send(
            {
                "event": "task",
                "id": task._uuid,
                "name": task.get_name(),
                "role": task._role.get_name() if task._role else None,
                "path": path or None,
                "line": int(line) if line.isdigit() else None,
                "counted": not handler and self._counted(task),
            }
        )

    def v2_playbook_on_task_start(self, task, is_conditional):
        self._task(task, False)

    def v2_playbook_on_handler_task_start(self, task):
        self._task(task, True)

    def v2_runner_on_start(self, host, task):
        self._started[(task._uuid, host.get_name())] = time.monotonic()
        self._send({"event": "running", "task": task._uuid, "host": host.get_name()})

    def _result(self, result, status, ignored=False):
        host = result._host.get_name()
        started = self._started.pop((result._task._uuid, host), None)
        event = {
            "event": "result",
            "task": result._task._uuid,
            "host": host,
            "status": status,
            "ignored": ignored,
            "duration": None if started is None else round(time.monotonic() - started, 3),
        }
        if not (result._task.no_log or result._result.get("_ansible_no_log")):
            event["msg"] = result._result.get("msg")
            event["diff"] = result._result.get("diff")
            if status == "failed":
                event["stderr"] = result._result.get("stderr")
        self._send(event)

    def v2_runner_on_ok(self, result):
        self._result(result, "changed" if result._result.get("changed") else "ok")

    def v2_runner_on_failed(self, result, ignore_errors=False):
        self._result(result, "failed", ignore_errors)

    def v2_runner_on_skipped(self, result):
        self._result(result, "skipped")

    def v2_runner_on_unreachable(self, result):
        self._result(result, "unreachable")

    def v2_playbook_on_stats(self, stats):
        self._send({"event": "stats", "hosts": {host: stats.summarize(host) for host in sorted(stats.processed)}})

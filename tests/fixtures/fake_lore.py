#!/usr/bin/env python3
"""A stand-in for `lore lsp` in tests. Logs every message it receives, one JSON object per line, to $FAKE_LORE_LOG.

$FAKE_LORE_PROTOCOL: the protocol version to report ("none" to report none). Default 1.
$FAKE_LORE_FAIL: when set, lore.openPreview answers with this error message.
"""
import json
import os
import sys

log_path = os.environ.get("FAKE_LORE_LOG")
protocol = os.environ.get("FAKE_LORE_PROTOCOL", "1")
fail = os.environ.get("FAKE_LORE_FAIL")
stdin, stdout = sys.stdin.buffer, sys.stdout.buffer
previews = 0


def log(msg):
    if log_path:
        with open(log_path, "a", encoding="utf-8") as f:
            f.write(json.dumps(msg) + "\n")


def send(msg):
    body = json.dumps({"jsonrpc": "2.0", **msg}).encode("utf-8")
    stdout.write(b"Content-Length: %d\r\n\r\n" % len(body) + body)
    stdout.flush()


def read():
    length = None
    while True:
        line = stdin.readline()
        if not line:
            return None
        line = line.strip()
        if not line:
            break
        name, _, value = line.decode("ascii").partition(":")
        if name.strip().lower() == "content-length":
            length = int(value)
    return json.loads(stdin.read(length).decode("utf-8"))


while True:
    msg = read()
    if msg is None:
        sys.exit(1)
    log(msg)
    method, mid = msg.get("method"), msg.get("id")
    if method == "initialize":
        caps = {"textDocumentSync": {"openClose": True, "change": 1}, "executeCommandProvider": {"commands": ["lore.openPreview"]}}
        if protocol != "none":
            caps["experimental"] = {"lore": {"protocolVersion": int(protocol)}}
        send({"id": mid, "result": {"capabilities": caps, "serverInfo": {"name": "lore", "version": "fake"}}})
    elif method == "workspace/executeCommand":
        if fail:
            send({"id": mid, "error": {"code": -32603, "message": fail}})
        else:
            previews += 1
            send({"id": mid, "result": {"url": "http://127.0.0.1:1/?t=fake-%d" % previews}})
    elif method == "shutdown":
        send({"id": mid, "result": None})
    elif method == "exit":
        sys.exit(0)
    elif mid is not None:
        send({"id": mid, "error": {"code": -32601, "message": "Unknown method: %s" % method}})

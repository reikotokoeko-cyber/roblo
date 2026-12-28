"""Offline CLI tests. All network connections are replaced before executing playtest.py."""
import contextlib
import datetime as dt
from email.parser import BytesParser
from email.policy import default
import hashlib
import http.client
import io
import json
import os
from pathlib import Path
import runpy
import shutil
import socket
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().with_name("playtest.py")
ROOT = SCRIPT.parent.parent
cfg = runpy.run_path(str(SCRIPT))
SHA = "abcd1234" * 5
ENV = {
    "GITHUB_ACTIONS": "true", "GITHUB_REPOSITORY": "reikotokoeko-cyber/roblo",
    "GITHUB_REPOSITORY_OWNER": "reikotokoeko-cyber", "GITHUB_REF": "refs/heads/main",
    "GITHUB_REF_TYPE": "branch", "GITHUB_REF_PROTECTED": "true",
    "GITHUB_EVENT_NAME": "workflow_dispatch", "GITHUB_ACTOR": "reikotokoeko-cyber",
    "GITHUB_TRIGGERING_ACTOR": "reikotokoeko-cyber", "GITHUB_RUN_ATTEMPT": "1",
    "GITHUB_WORKFLOW_REF": "reikotokoeko-cyber/roblo/.github/workflows/playtest.yml@refs/heads/main",
    "GITHUB_SHA": SHA, "GITHUB_WORKFLOW_SHA": SHA, "GITHUB_RUN_ID": "123",
    "CONFIRM_VERSION": "0.1.3", "CONFIRM_PREVIOUS": "7", "CONFIRM_PLAYTEST": "true",
}
FAKE = "local-only-placeholder-" + "z" * 20
GH = "local-test-github"
SOURCE, FILE = "Geroi_Winter.rbxlx", "Geroi_Solstice_013.rbxlx"


class FakeResponse:
    def __init__(self, status, data):
        self.status = status
        self.raw = data if isinstance(data, bytes) else json.dumps(data).encode()

    def read(self, limit):
        return self.raw[:limit]


class Wire:
    def __init__(self, problem=""):
        self.calls = []
        self.problem = problem
        self.claimed = False
        self.validated = False
        self.posted = 0
        self.gets = 0
        self.heads = 0
        self.bad = []
        self.op = "operations/dry_run-013"
        self.lease = dict(id=21, task="winter-1168568393-from-7", environment="roblox-playtest", sha=SHA)

    def connection(self, host, timeout, context):
        outer = self

        class Conn:
            def request(self, method, path, *, body, headers):
                outer.calls.append((host, method, path))
                try:
                    self.answer = outer.respond(host, method, path, body, headers)
                except AssertionError as e:
                    outer.bad.append(str(e))
                    raise

            def getresponse(self):
                return self.answer

            def close(self):
                pass

        return Conn()

    def respond(self, host, method, path, body, h):
        problem = self.problem
        assert FAKE not in path and GH not in path
        if host == "api.github.com":
            assert h["Authorization"] == "Bearer " + GH and "x-api-key" not in h
            assert not body or FAKE.encode() not in body
            if path == cfg["HEAD"] and method == "GET":
                self.heads += 1
                stale = problem == "stale" or (self.heads == 2 and problem == "changed")
                return FakeResponse(200, {"name": "main", "protected": problem != "not-protected",
                                          "commit": {"sha": "e"*40 if stale else SHA}})
            if path == cfg["CLAIMS"] and method == "GET":
                if self.claimed and problem == "race":
                    return FakeResponse(200, [self.lease, self.lease])
                if self.claimed and problem == "uncertain-list":
                    return FakeResponse(200, [])
                return FakeResponse(200, [self.lease] if self.claimed else [])
            if path == cfg["DEPLOYS"] and method == "POST":
                obj = json.loads(body)
                assert obj["auto_merge"] is False and obj["production_environment"] is False
                assert obj["ref"] == SHA and obj["task"] == self.lease["task"]
                assert obj["environment"] == self.lease["environment"]
                assert not self.claimed
                if problem == "deny-guard":
                    return FakeResponse(403, {"error": FAKE})
                self.claimed = True
                if problem == "lost-guard":
                    raise TimeoutError(FAKE)
                return FakeResponse(201, self.lease)
            if path == cfg["DEPLOYS"] + "/21/statuses" and method == "POST":
                assert self.posted == 1 and self.gets > 0
                assert json.loads(body)["state"] == "success"
                return FakeResponse(403 if problem == "receipt-unavailable" else 201, {})
            raise AssertionError("Unexpected GitHub route")
        assert host == "apis.roblox.com" and "Authorization" not in h
        if path == "/universes/v1/places/1168568393/universe" and method == "GET":
            assert "x-api-key" not in h and body is None
            return FakeResponse(200, {"universeId": 888 if problem == "universe" else 479640632})
        if path == "/api-keys/v1/introspect" and method == "POST":
            assert "x-api-key" not in h and json.loads(body) == {"apiKey": FAKE}
            days = {"expired": -1, "long": 9}.get(problem, 1)
            expiry = dt.datetime.now(dt.timezone.utc) + dt.timedelta(days=days)
            row = dict(name="universe", operations=["publish"], universeIds=["479640632"])
            meta = dict(enabled=True, expired=False, expirationTimeUtc=expiry.isoformat(), scopes=[row])
            if problem == "wildcard":
                row["universeIds"] = ["*"]
            if problem == "two":
                row["universeIds"].append("444")
            if problem == "extra":
                row["operations"].append("read")
            if problem == "extra-scope":
                meta["scopes"].append(row)
            if problem == "disabled":
                meta["enabled"] = False
            if problem == "no-expiry":
                del meta["expirationTimeUtc"]
            if problem == "bad-date":
                meta["expirationTimeUtc"] = FAKE
            if problem == "denied":
                return FakeResponse(403, {"message": FAKE})
            return FakeResponse(200, meta)
        assert h["x-api-key"] == FAKE
        if path == "/assets/v1/assets/1168568393" and method == "PATCH":
            self.posted += 1
            assert self.claimed and self.heads == 2 and self.posted == 1
            assert FAKE.encode() not in body and GH.encode() not in body
            parts = list(BytesParser(policy=default).parsebytes(
                ("Content-Type: " + h["Content-Type"] + "\r\n\r\n").encode() + body).iter_parts())
            assert len(parts) == 2
            assert parts[0].get_param("name", header="content-disposition") == "request"
            assert json.loads(parts[0].get_payload(decode=True)) == {
                "assetId": 1168568393, "assetType": "Place", "published": True}
            assert parts[1].get_param("name", header="content-disposition") == "fileContent"
            assert parts[1].get_content_type() == "application/xml"
            assert parts[1].get_filename() == FILE
            assert hashlib.sha256(parts[1].get_payload(decode=True)).hexdigest() == cfg["PIN"]
            self.validated = True
            if problem == "lost":
                raise TimeoutError(FAKE)
            if problem == "invalid-json":
                return FakeResponse(200, b"<!doctype html>")
            if problem in ("redirect", "limit", "server", "reject"):
                return FakeResponse({"redirect": 307, "limit": 429, "server": 503, "reject": 403}[problem],
                                    {"path": FAKE})
            return FakeResponse(200, {"path": "operations/../../bad" if problem == "path" else self.op})
        if path == "/assets/v1/" + self.op and method == "GET":
            assert self.posted == 1
            self.gets += 1
            if self.gets == 1 or problem == "pending":
                return FakeResponse(200, {"done": False, "path": self.op})
            if problem == "poll-down":
                raise OSError(FAKE)
            item = {"path": "assets/1168568393", "revisionId": "8", "isPublished": True}
            data = {"path": self.op, "done": True, "response": item}
            if problem == "unpublished":
                item["isPublished"] = False
            if problem == "wrong-place":
                item["path"] = "assets/99"
            if problem == "wrong-op":
                data["path"] = "operations/not_the_requested_op"
            if problem == "no-version":
                del item["revisionId"]
            if problem == "old":
                item["revisionId"] = 7
            if problem == "error":
                data["error"] = {"message": FAKE}
            return FakeResponse(200, data)
        raise AssertionError("Unexpected Roblox request")


def cli(action, env, wire):
    sink = io.StringIO()
    with patch.dict(os.environ, env, clear=True), patch.object(sys, "argv", [str(SCRIPT), action]), \
         patch.object(http.client, "HTTPSConnection", wire.connection), \
         patch.object(socket, "create_connection", side_effect=AssertionError("No live calls")), \
         patch.object(time, "sleep", lambda _: None), \
         contextlib.redirect_stdout(sink), contextlib.redirect_stderr(sink):
        with unittest.TestCase().assertRaises(SystemExit) as stopped:
            runpy.run_path(str(SCRIPT), run_name="__main__")
    output = sink.getvalue()
    assert not wire.bad and FAKE not in output and GH not in output, "Protocol or output violation"
    return stopped.exception.code, output


class DryRun(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.tmp.cleanup)
        os.chdir(cls.tmp.name)
        cls.addClassCleanup(os.chdir, ROOT)
        Path("build").mkdir()
        for rel in (SOURCE, "SHA256SUMS", "build/verify.log"):
            shutil.copyfile(ROOT / rel, rel)
        wire = Wire()
        assert cli("report", ENV, wire)[0] == 0 and not wire.calls
        Path("dist").rename("candidate")
        for entry in Path("candidate").iterdir():
            assert FAKE.encode() not in entry.read_bytes() and GH.encode() not in entry.read_bytes()
        cls.env = dict(ENV, ROBLOX_PUBLISH_KEY=FAKE, GH_TOKEN=GH, GITHUB_STEP_SUMMARY="summary.txt")

    def call(self, wire, change=None):
        result = cli("publish", {**self.env, **(change or {})}, wire)
        if Path("summary.txt").exists():
            output = Path("summary.txt").read_text()
            self.assertNotIn(FAKE, output)
            self.assertNotIn(GH, output)
        return result

    def test_01_owner_success(self):
        self.assertEqual(cli("check", ENV, Wire())[0], 0)
        wire = Wire()
        status, log = self.call(wire)
        self.assertEqual(status, 0, log)
        self.assertIn("confirmed published revision #8", log)
        self.assertTrue(wire.validated)
        self.assertEqual((wire.posted, wire.gets), (1, 2))
        report = Path("candidate/verification.json")
        saved = report.read_bytes()
        try:
            fresh = dict(ENV, GITHUB_RUN_ID="321")
            report.write_bytes(cfg["encode"](cfg["stamp"](fresh)) + b"\n")
            code, log = self.call(wire, {"GITHUB_RUN_ID": "321"})
            self.assertEqual(code, 1)
            self.assertIn("guard exists", log)
        finally:
            report.write_bytes(saved)
        self.assertEqual(self.call(wire)[0], 1)
        self.assertEqual(wire.posted, 1)

    def test_02_untrusted(self):
        for name, value in {
            "GITHUB_ACTOR": "outsider", "GITHUB_TRIGGERING_ACTOR": "other",
            "GITHUB_REF": "refs/heads/test", "GITHUB_REF_TYPE": "tag",
            "GITHUB_REF_PROTECTED": "false", "GITHUB_EVENT_NAME": "pull_request",
            "GITHUB_REPOSITORY": "fork/roblo", "GITHUB_REPOSITORY_OWNER": "fork",
            "GITHUB_WORKFLOW_SHA": "d"*40, "GITHUB_WORKFLOW_REF": "other", "GITHUB_RUN_ATTEMPT": "2",
            "CONFIRM_PREVIOUS": "6", "CONFIRM_VERSION": "0.1.3\nx", "CONFIRM_PLAYTEST": "false",
            "ROBLOX_PUBLISH_KEY": "", "GH_TOKEN": "", "GITHUB_RUN_ID": "2",
        }.items():
            with self.subTest(field=name):
                wire = Wire()
                self.assertEqual(self.call(wire, {name: value})[0], 1)
                self.assertFalse(wire.calls)

    def test_03_reject_tampering(self):
        for name in (FILE, "verification.json", "SHA256SUMS", "extra"):
            path = Path("candidate") / name
            old = path.read_bytes() if path.exists() else None
            path.write_bytes(b"!" + old[1:] if old else b"unexpected")
            try:
                wire = Wire()
                self.assertEqual(self.call(wire)[0], 1)
                self.assertFalse(wire.calls)
            finally:
                if old is not None:
                    path.write_bytes(old)
                else:
                    path.unlink()

    def test_04_safe_stops(self):
        for case in ("stale", "not-protected", "universe", "wildcard", "two", "extra", "extra-scope",
                     "expired", "long", "disabled", "no-expiry", "bad-date", "denied",
                     "deny-guard", "lost-guard", "race", "uncertain-list", "changed"):
            with self.subTest(case=case):
                wire = Wire(case)
                self.assertEqual(self.call(wire)[0], 1)
                self.assertTrue(wire.calls)
                self.assertEqual(wire.posted, 0)

    def test_05_no_duplicate_even_after_interruption(self):
        for case in ("lost", "invalid-json", "redirect", "limit", "server", "reject", "path", "pending",
                     "poll-down", "unpublished", "wrong-place", "wrong-op", "no-version", "old", "error"):
            with self.subTest(case=case):
                wire = Wire(case)
                code, log = self.call(wire)
                self.assertEqual(code, 1)
                self.assertNotIn("confirmed published revision", log)
                self.assertTrue(wire.validated)
                self.assertTrue(wire.claimed)
                wire.problem = ""
                self.assertEqual(self.call(wire)[0], 1)
                self.assertEqual(wire.posted, 1)

    def test_06_receipt_failure_does_not_resend(self):
        wire = Wire("receipt-unavailable")
        self.assertEqual(self.call(wire)[0], 0)
        self.assertEqual(self.call(wire)[0], 1)
        self.assertEqual(wire.posted, 1)

    def test_07_credential_errors_and_old_dispatch(self):
        for changes, expected in (
            ({"GH_TOKEN": ""}, "Missing GitHub deployment token"),
            ({"ROBLOX_PUBLISH_KEY": ""}, "ROBLOX_PUBLISH_KEY missing"),
            ({"ROBLOX_PUBLISH_KEY": FAKE + "\n"}, "invalid format"),
            ({"CONFIRM_VERSION": "0.1.2"}, "Playtest confirmations required"),
            ({"CONFIRM_PREVIOUS": "8"}, "Playtest confirmations required"),
        ):
            wire = Wire()
            code, output = self.call(wire, changes)
            self.assertEqual(code, 1)
            self.assertIn(expected, output)
            self.assertFalse(wire.calls)

    def test_08_solstice_identity(self):
        report = json.loads(Path("candidate/verification.json").read_text())
        self.assertEqual(report["version"], "0.1.3")
        self.assertEqual(report["sha256"], "a6a0c9b0253b12d540751e2e32b0ae8ea226f04d59e4f236460dde7bef946b2d")
        self.assertEqual(report["bytes"], 10798461)
        self.assertEqual(report["previous"], 7)
        self.assertEqual(report["universe"], 479640632)
        self.assertEqual(report["place"], 1168568393)
        self.assertEqual(Path("candidate", FILE).read_bytes(), Path(SOURCE).read_bytes())

    def test_09_missing_evidence(self):
        record = Path("build/verify.log")
        original = record.read_text()
        try:
            for label, prefix in cfg["AUDIT"].items():
                with self.subTest(check=label):
                    record.write_text(original.replace(prefix, "omitted"))
                    self.assertEqual(cli("report", ENV, Wire())[0], 1)
                    self.assertFalse(Path("dist").exists())
        finally:
            record.write_text(original)


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Python assertions required")
    unittest.main(verbosity=2)

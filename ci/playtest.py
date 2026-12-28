"""One shot, owner-approved publication of the pinned Solstice playtest.

No URL, scope, secret or payload may be supplied as a command-line argument.
Keyless code paths (report, check and tests) never call Roblox.
"""
import datetime as dt
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import secrets
import ssl
import sys
import time

REPO = "reikotokoeko-cyber/roblo"
OWNER = REPO.split("/")[0]
BRANCH = "refs/heads/main"
WORKFLOW = REPO + "/.github/workflows/playtest.yml@" + BRANCH
UNIVERSE, PLACE = 479640632, 1168568393
VERSION, PREVIOUS = "0.1.3", 7
PREVIOUS_SHA = "e9093f3e10aadee9a8d408b0384dda7a12a970d9106c4479830cc0de476a8935"
PIN = "a6a0c9b0253b12d540751e2e32b0ae8ea226f04d59e4f236460dde7bef946b2d"
SOURCE = "Geroi_Winter.rbxlx"  # Local Rojo path shared with the offline test harness.
SIZE, FILE = 10798461, "Geroi_Solstice_013.rbxlx"
ENVIRONMENT = "roblox-playtest"
# Preserve the same reservation for all releases replacing #7, including the older candidate.
TASK = f"winter-{PLACE}-from-{PREVIOUS}"
BASE = "/repos/" + REPO
HEAD = BASE + "/branches/main"
DEPLOYS = BASE + "/deployments"
CLAIMS = DEPLOYS + f"?task={TASK}&environment={ENVIRONMENT}&per_page=2"
MAP = f"/universes/v1/places/{PLACE}/universe"
PROBE = "/api-keys/v1/introspect"
TARGET = f"/assets/v1/assets/{PLACE}"
OP = r"operations/[a-zA-Z0-9_-]{1,240}"
HISTORY = f"https://create.roblox.com/dashboard/creations/experiences/{UNIVERSE}/places/{PLACE}/version-history"
AUDIT = {
    "rebuild": "PASS: clean regeneration of Camp, Tent and Buildings",
    "sources": f"PASS: all 18 scripts match source. SHA256 {PIN}",
    "map": "PASS: 320 x 288 snow valley, 9 landmarks, 5 bridges",
    "isolation": "PASS: Moon read-only migration, active lease blocked",
    "profileVersion": f"PASS: Solstice {VERSION} and profile version v3",
    "industry": "PASS: 5 native plan previews via Journal",
    "celebration": "PASS: navigation, three beacons, two sleigh transfers, festival",
    "residents": "PASS: 6 residents summoned via Book, mixed jobs",
    "mobile": "PASS: complete mobile controller scenario, simulated services and inputs only",
    "profiles": "PASS: Moon #7 synthetic partial build at 4 stages",
    "rejoin": "PASS: embedded Winter server imported #7 paid frame + carry",
    "engine": "PASS: both embedded entrypoints",
    "complete": "PASS: offline only.",
}


class Stop(Exception):
    """Messages come from constants, never from a remote body or user input."""


def require(ok, reason):
    if not ok:
        raise Stop(reason)


def encode(obj):
    return json.dumps(obj, separators=(",", ":"), sort_keys=True).encode("ascii")


def summary(message):
    print(message, flush=True)
    path = os.getenv("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a", encoding="utf8") as f:
            f.write(message + "\n\n")


def stamp(env):
    sha, run = env.get("GITHUB_SHA", ""), env.get("GITHUB_RUN_ID", "")
    attempt = env.get("GITHUB_RUN_ATTEMPT", "")
    require(re.fullmatch("[a-f0-9]{40}", sha) and re.fullmatch("[1-9][0-9]{0,22}", run)
            and re.fullmatch("[1-9][0-9]{0,5}", attempt), "Invalid workflow identity.")
    return dict(version=VERSION, place=PLACE, universe=UNIVERSE, previous=PREVIOUS,
                previousSha256=PREVIOUS_SHA, bytes=SIZE, sha256=PIN, commit=sha,
                run=run, attempt=attempt, checks=sorted(AUDIT), type="offline")


def gate(env):
    rules = {"GITHUB_ACTIONS": "true", "GITHUB_REPOSITORY": REPO,
             "GITHUB_REPOSITORY_OWNER": OWNER, "GITHUB_REF": BRANCH,
             "GITHUB_REF_TYPE": "branch", "GITHUB_REF_PROTECTED": "true",
             "GITHUB_EVENT_NAME": "workflow_dispatch", "GITHUB_WORKFLOW_REF": WORKFLOW,
             "GITHUB_ACTOR": OWNER, "GITHUB_TRIGGERING_ACTOR": OWNER,
             "GITHUB_RUN_ATTEMPT": "1", "CONFIRM_VERSION": VERSION,
             "CONFIRM_PREVIOUS": str(PREVIOUS), "CONFIRM_PLAYTEST": "true"}
    require(all(env.get(k) == v for k, v in rules.items()),
            "Owner, protected main, first attempt and Playtest confirmations required.")
    stamp(env)
    require(env.get("GITHUB_WORKFLOW_SHA") == env["GITHUB_SHA"], "Workflow and commit differ.")


def binary(folder, filename=FILE):
    path = folder / filename
    require(path.is_file() and not path.is_symlink() and path.stat().st_size == SIZE,
            "Wrong place file or size.")
    data = path.read_bytes()
    require(hashlib.sha256(data).hexdigest() == PIN, "Wrong map digest.")
    return data


def report(env, root, out):
    data = binary(root, SOURCE)
    lines = (root / "build/verify.log").read_text(encoding="utf8").splitlines()
    for prefix in AUDIT.values():
        require(any(line.startswith(prefix) for line in lines), "Incomplete verification log.")
    require(lines[-1].startswith(AUDIT["complete"]), "Incomplete test run.")
    require((root / "SHA256SUMS").read_text().strip() == f"{PIN}  {SOURCE}", "Release pin mismatch.")
    info = stamp(env)
    out.mkdir(exist_ok=False)
    (out / FILE).write_bytes(data)
    (out / "SHA256SUMS").write_text(f"{PIN}  {FILE}\n", encoding="ascii")
    (out / "verification.json").write_bytes(encode(info) + b"\n")
    summary(f"Solstice {VERSION} · offline tests passed · {SIZE} bytes · SHA-256 {PIN}")
    summary(f"Previous version to retain: #{PREVIOUS} · SHA-256 {PREVIOUS_SHA}. "
            "Check active revision, closed Playtest and the separate save before approving.")


def artifact(env, folder):
    names = {FILE, "verification.json", "SHA256SUMS"}
    require(not folder.is_symlink() and {p.name for p in folder.iterdir()} == names and
            all(p.is_file() and not p.is_symlink() for p in folder.iterdir()), "Unexpected artifact files.")
    require((folder / "verification.json").read_bytes() == encode(stamp(env)) + b"\n",
            "Artifact belongs to another run.")
    require((folder / "SHA256SUMS").read_bytes() == f"{PIN}  {FILE}\n".encode("ascii"),
            "Checksum manifest changed.")
    return binary(folder)


def exchange(method, path, *, gh=None, key=None, body=None, content=None):
    """One verified HTTPS exchange. No ambient proxies, redirects or automatic retries."""
    headers = {"Accept": "application/json", "Cache-Control": "no-store",
               "User-Agent": f"Solstice-Playtest/{VERSION}"}
    if gh is not None:
        allowed = ((method == "GET" and path in (HEAD, CLAIMS) and body is None) or
                   (method == "POST" and (path == DEPLOYS or
                    re.fullmatch(DEPLOYS + r"/[1-9][0-9]*/statuses", path)) and
                    content == "application/json"))
        require(allowed and key is None, "Unexpected GitHub target.")
        host = "api.github.com"
        headers.update({"Authorization": "Bearer " + gh, "X-GitHub-Api-Version": "2022-11-28"})
    else:
        allowed = ((method == "GET" and path == MAP and key is None and body is None) or
                   (method == "POST" and path == PROBE and key is None and content == "application/json") or
                   (method == "PATCH" and path == TARGET and key and body and
                    content and content.startswith("multipart/form-data; boundary=")) or
                   (method == "GET" and key and body is None and re.fullmatch("/assets/v1/" + OP, path)))
        require(allowed, "Unexpected Roblox target.")
        host = "apis.roblox.com"
        if key:
            headers["x-api-key"] = key
    if content:
        headers["Content-Type"] = content
    conn = http.client.HTTPSConnection(host, timeout=45 if method == "PATCH" else 12,
                                       context=ssl.create_default_context())
    try:
        conn.request(method, path, body=body, headers=headers)
        r = conn.getresponse()
        require(200 <= r.status < 300 and (gh is None or method != "POST" or r.status == 201),
                f"{host} {method} HTTP {int(r.status)}.")
        raw = r.read(524289)
        require(len(raw) <= 524288, "Oversized response.")
        return json.loads(raw)
    finally:
        conn.close()


def scope(meta):
    require(isinstance(meta, dict) and meta.get("enabled") is True and meta.get("expired") is False,
            "Inactive publish key.")
    rows = meta.get("scopes")
    require(type(rows) is list and len(rows) == 1 and isinstance(rows[0], dict), "Only one scope allowed.")
    row = rows[0]
    ids = row.get("universeIds")
    require(row.get("name") == "universe" and row.get("operations") == ["publish"] and
            type(ids) is list and len(ids) == 1 and type(ids[0]) in (int, str) and str(ids[0]) == str(UNIVERSE)
            and not any(v for k, v in row.items() if k not in ("name", "operations", "universeIds")),
            "Expected only universe:publish for 479640632.")
    expiry = meta.get("expirationTimeUtc")
    require(isinstance(expiry, str), "Set an expiry time.")
    until = dt.datetime.fromisoformat(expiry.replace("Z", "+00:00"))
    require(until.tzinfo and 600 < (until - dt.datetime.now(dt.timezone.utc)).total_seconds() <= 7*86400,
            "Key must expire in 10 minutes to 7 days.")


def form(data):
    boundary = "solstice" + secrets.token_hex(24)
    head = (f"--{boundary}\r\n" 'Content-Disposition: form-data; name="request"\r\n\r\n').encode("ascii")
    meta = encode({"assetId": PLACE, "assetType": "Place", "published": True})
    part = (f"\r\n--{boundary}\r\n"
            f'Content-Disposition: form-data; name="fileContent"; filename="{FILE}"\r\n'
            "Content-Type: application/xml\r\n\r\n").encode("ascii")
    return head + meta + part + data + f"\r\n--{boundary}--\r\n".encode("ascii"), \
        "multipart/form-data; boundary=" + boundary


def main_head(sha, gh):
    branch = exchange("GET", HEAD, gh=gh)
    require(branch.get("name") == "main" and branch.get("protected") is True
            and branch.get("commit", {}).get("sha") == sha, "Protected main no longer matches this run.")


def claim(sha, gh):
    """A durable prior-version guard. Never delete it, even on timeouts or cancellation."""
    require(exchange("GET", CLAIMS, gh=gh) == [], "Prior submission guard exists. Check version history.")
    data = dict(ref=sha, task=TASK, environment=ENVIRONMENT, production_environment=False,
                auto_merge=False, description=f"Reserved place {PLACE} after #{PREVIOUS} for {PIN}")
    result = exchange("POST", DEPLOYS, gh=gh, body=encode(data), content="application/json")
    ident = result.get("id")
    require(type(ident) is int and ident > 0 and result.get("sha") == sha and
            result.get("task") == TASK and result.get("environment") == ENVIRONMENT,
            "No confirmed reservation.")
    # Never treat empty/ambiguous reads as permission to send.
    rows = exchange("GET", CLAIMS, gh=gh)
    require(type(rows) is list and len(rows) == 1 and rows[0].get("id") == ident and
            rows[0].get("sha") == sha and rows[0].get("task") == TASK and
            rows[0].get("environment") == ENVIRONMENT, "Cannot verify exclusive reservation.")
    return ident


def receipt(key, answer):
    op = answer.get("path")
    require(type(op) is str and re.fullmatch(OP, op), "Operation not confirmed.")
    for i in range(24):
        if i:
            time.sleep(4)
        row = exchange("GET", "/assets/v1/" + op, key=key)
        require(row.get("path", op) == op and row.get("error") is None, "Operation rejected.")
        if row.get("done") is not True:
            continue
        item = row.get("response")
        require(type(item) is dict and item.get("path") == f"assets/{PLACE}" and
                item.get("isPublished") is True, "Published place not confirmed.")
        v = item.get("revisionId")
        require(type(v) in (int, str) and re.fullmatch("[1-9][0-9]{0,11}", str(v))
                and int(v) > PREVIOUS, "Revision not confirmed.")
        return int(v)
    raise Stop("Processing not confirmed.")


def publish(env, folder):
    gate(env)
    data = artifact(env, folder)
    gh, key = env.get("GH_TOKEN", ""), env.get("ROBLOX_PUBLISH_KEY", "")
    require(gh, "Missing GitHub deployment token. No requests sent.")
    require(key, "ROBLOX_PUBLISH_KEY missing from the approved job. No requests sent.")
    require(re.fullmatch(r"[!-~]{20,8192}", key),
            "ROBLOX_PUBLISH_KEY has invalid format. No requests sent.")
    sha = env["GITHUB_SHA"]
    main_head(sha, gh)
    mapping = exchange("GET", MAP)
    require(str(mapping.get("universeId")) == str(UNIVERSE), "Place belongs to a different universe.")
    scope(exchange("POST", PROBE, body=encode({"apiKey": key}), content="application/json"))
    body, content = form(data)
    guard = claim(sha, gh)
    main_head(sha, gh)
    summary(f"Reserved one submission for place {PLACE}, previous #{PREVIOUS}. "
            f"Do not retry. Check [version history]({HISTORY}) if interrupted.")
    # The sole irreversible request. Neither errors nor missing responses loop back.
    answer = exchange("PATCH", TARGET, key=key, body=body, content=content)
    revision = receipt(key, answer)
    summary(f"Roblox confirmed published revision #{revision} for {PLACE} in {UNIVERSE}. "
            f"Previous #{PREVIOUS}. SHA-256 {PIN}. Verify Playtest access and rejoin on device.")
    try:
        status = {"state": "success", "description": f"Roblox confirmed revision {revision}",
                  "auto_inactive": False}
        exchange("POST", f"{DEPLOYS}/{guard}/statuses", gh=gh, body=encode(status), content="application/json")
    except Exception:
        summary("GitHub receipt unavailable. Roblox confirmed publication. Do not resend.")
    return revision


def main():
    try:
        action, = sys.argv[1:]
        here = Path.cwd()
        if action == "report":
            report(os.environ, here, here / "dist")
        elif action == "check":
            gate(os.environ)
        elif action == "publish":
            publish(os.environ, here / "candidate")
        else:
            raise Stop("Unknown command.")
        return 0
    except Exception as exc:
        # Never print remote payloads, headers, secrets, stack frames or arbitrary error text.
        print(str(exc) if isinstance(exc, Stop) else "No verified result.", flush=True)
        print(f"Stop. Do not repeat a submission. Verify {HISTORY}", flush=True)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())

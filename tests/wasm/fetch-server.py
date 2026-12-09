# ADDRESS FETCH test server (tests/wasm/fetch.rex): python3 fetch-server.py PORT
import sys, time, json
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body, ctype="text/plain", extra=()):
        b = body if isinstance(body, bytes) else body.encode()
        self.send_response(code); self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(b))); self.send_header("Access-Control-Allow-Origin", "*"); self.send_header("Access-Control-Expose-Headers", "X-Answer")
        for k, v in extra: self.send_header(k, v)
        self.end_headers()
        if self.command != "HEAD":
            try: self.wfile.write(b)
            except (BrokenPipeError, ConnectionResetError): pass   # the client gave up (TIMEOUT)
    def route(self):
        n = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(n).decode() if n else ""
        p = self.path
        if p == "/data.json":
            self.send(200, json.dumps({"items": [{"name": "uno"}, {"name": "dos", "tags": ["a", "b"]}],
                "count": 2, "ok": True, "none": None, "Mixed Case": "yes"}), "application/json", [("X-Answer", "42")])
        elif p == "/text": self.send(200, "l1\r\nl2\r\n")
        elif p == "/echo": self.send(200, self.command + "|" + (self.headers.get("X-Test") or "-") + "|" + body)
        elif p == "/ctype": self.send(200, (self.headers.get("Content-Type") or "-") + "|" + body)
        elif p == "/slow": time.sleep(3); self.send(200, "late")
        elif p == "/bin": self.send(200, bytes(range(256)), "application/octet-stream")
        else: self.send(404, "not here")
    def do_OPTIONS(self):
        self.send_response(204)
        for k, v in (("Access-Control-Allow-Origin", "*"), ("Access-Control-Allow-Headers", "*"),
                     ("Access-Control-Allow-Methods", "GET, HEAD, POST, PUT, PATCH, DELETE"),
                     ("Access-Control-Expose-Headers", "X-Answer")):
            self.send_header(k, v)
        self.end_headers()
    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = do_HEAD = route
ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()

"""A loopback-only document gateway for the synthetic IAM scenarios."""

import json
from http.client import HTTPConnection, HTTPException
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent.parent
LOOPBACK = "127.0.0.1"
DECISION_PATH = "/v1/data/iam/documents/allow"


def ask_opa(opa_port, decision_input):
    """Return a boolean decision, or None if there is no usable decision."""
    connection = HTTPConnection(LOOPBACK, opa_port, timeout=2)
    try:
        connection.request(
            "POST", DECISION_PATH, json.dumps({"input": decision_input}),
            headers={"Content-Type": "application/json"},
        )
        response = connection.getresponse()
        if response.status != 200:
            return None
        payload = json.load(response)
    except (OSError, HTTPException, ValueError):
        return None
    finally:
        connection.close()

    result = payload.get("result") if isinstance(payload, dict) else None
    return result if isinstance(result, bool) else None


def make_server(port=8080, opa_port=8181):
    scenarios = json.loads((ROOT / "fixtures/scenarios.json").read_text(encoding="utf-8"))["scenarios"]
    documents = json.loads((ROOT / "demo/documents.json").read_text(encoding="utf-8"))

    class GatewayHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            path = urlsplit(self.path).path
            prefix = "/scenarios/"
            scenario = scenarios.get(path.removeprefix(prefix)) if path.startswith(prefix) else None
            if scenario is None:
                self.respond_json(404, {"error": "unknown scenario"})
                return

            # The URL selects a fixed scenario. Identity and delegation come from
            # that server-side fixture, as they would from trusted context in an app.
            result = ask_opa(opa_port, scenario)
            if result is True:
                document_id = scenario["document"]
                document = {"id": document_id, **documents[document_id]}
                self.respond_json(200, {"document": document})
            elif result is False:
                self.respond_json(403, {"error": "policy denied the request"})
            else:
                self.respond_json(503, {"error": "policy decision unavailable"})

        def respond_json(self, status, payload):
            body = json.dumps(payload).encode("utf-8") + b"\n"
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

    return ThreadingHTTPServer((LOOPBACK, port), GatewayHandler)


if __name__ == "__main__":
    with make_server() as gateway:
        print(f"Document gateway at http://{LOOPBACK}:{gateway.server_port}", flush=True)
        try:
            gateway.serve_forever()
        except KeyboardInterrupt:
            pass

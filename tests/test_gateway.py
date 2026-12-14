import json
import unittest
from contextlib import contextmanager
from http.client import HTTPConnection
from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Thread

from demo.gateway import make_server


@contextmanager
def serve(server):
    with server:
        thread = Thread(target=server.serve_forever, kwargs={"poll_interval": 0.01})
        thread.start()
        try:
            yield server.server_port
        finally:
            server.shutdown()
            thread.join()


def get(port, path):
    connection = HTTPConnection("127.0.0.1", port, timeout=3)
    try:
        connection.request("GET", path)
        response = connection.getresponse()
        return response.status, json.load(response)
    finally:
        connection.close()


class GatewayTest(unittest.TestCase):
    def make_opa_stub(self, payload, status=200):
        requests = []

        class OPAStub(BaseHTTPRequestHandler):
            def do_POST(self):
                body = self.rfile.read(int(self.headers["Content-Length"]))
                requests.append((self.path, json.loads(body)))
                self.send_response(status)
                self.end_headers()
                self.wfile.write(payload)

            def log_message(self, *_):
                pass

        return HTTPServer(("127.0.0.1", 0), OPAStub), requests

    def test_agent_allow_sends_server_resolved_context(self):
        opa, requests = self.make_opa_stub(b'{"result":true}')
        with serve(opa) as opa_port, serve(make_server(0, opa_port)) as gateway_port:
            status, body = get(gateway_port, "/scenarios/agent-allow?user=devon")

        self.assertEqual(status, 200)
        self.assertEqual(body["document"]["id"], "iam-runbook")
        self.assertEqual(requests, [("/v1/data/iam/documents/allow", {"input": {
            "mode": "agent", "user": "maya", "agent": "research-assistant",
            "action": "read", "document": "iam-runbook",
            "delegation": {"user": "maya", "agent": "research-assistant",
                           "action": "read", "document": "iam-runbook"},
        }})])

    def test_explicit_deny_withholds_the_document(self):
        opa, requests = self.make_opa_stub(b'{"result":false}')
        with serve(opa) as opa_port, serve(make_server(0, opa_port)) as gateway_port:
            status, body = get(gateway_port, "/scenarios/agent-deny")

        self.assertEqual(status, 403)
        self.assertNotIn("document", body)
        self.assertEqual(requests[0][1]["input"]["delegation"]["document"], "operations-handbook")

    def test_invalid_opa_decisions_withhold_the_document(self):
        cases = [(b"{}", 200), (b'{"result":"true"}', 200), (b'{"result":1}', 200),
                 (b"not JSON", 200), (b'{"result":true}', 500)]
        for payload, opa_status in cases:
            with self.subTest(payload=payload, opa_status=opa_status):
                opa, _ = self.make_opa_stub(payload, opa_status)
                with serve(opa) as opa_port, serve(make_server(0, opa_port)) as gateway_port:
                    status, body = get(gateway_port, "/scenarios/direct-allow")
                self.assertEqual(status, 503)
                self.assertNotIn("document", body)

    def test_unavailable_opa_withholds_the_document(self):
        opa, _ = self.make_opa_stub(b'{}')
        opa_port = opa.server_port
        opa.server_close()
        with serve(make_server(0, opa_port)) as gateway_port:
            status, body = get(gateway_port, "/scenarios/direct-allow")
        self.assertEqual(status, 503)
        self.assertNotIn("document", body)

    def test_unknown_scenario_does_not_call_opa(self):
        opa, requests = self.make_opa_stub(b'{"result":true}')
        with serve(opa) as opa_port, serve(make_server(0, opa_port)) as gateway_port:
            status, body = get(gateway_port, "/scenarios/unknown")
        self.assertEqual(status, 404)
        self.assertNotIn("document", body)
        self.assertEqual(requests, [])

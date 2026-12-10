"""Post a CI failure alert to Discord or verify it against a local receiver."""
import json
import os
from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Thread
from urllib.error import HTTPError, URLError
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def post(url, payload):
    request = Request(
        url,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json", "User-Agent": "DataGuardMX-CI/1.0"},
        method="POST",
    )
    try:
        with build_opener(NoRedirect()).open(request, timeout=15) as response:
            return response.status
    except HTTPError as error:
        raise SystemExit(f"El webhook respondió HTTP {error.code}.") from None
    except (URLError, TimeoutError, ValueError):
        raise SystemExit("No se pudo conectar al webhook.") from None


def verify_local(payload):
    received = []

    class Receiver(BaseHTTPRequestHandler):
        def do_POST(self):
            received.append(json.loads(self.rfile.read(int(self.headers["Content-Length"]))))
            self.send_response(204)
            self.end_headers()

    with HTTPServer(("127.0.0.1", 0), Receiver) as server:
        thread = Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            status = post(f"http://127.0.0.1:{server.server_port}/webhook", payload)
        finally:
            server.shutdown()
            thread.join()
    if status != 204 or received != [payload]:
        raise SystemExit("El receptor de prueba no recibió la alerta esperada.")
    print("Webhook de prueba: HTTP 204 y contenido verificado.")
    print(payload["content"])


def main():
    results = json.loads(os.environ["CI_RESULTS"])
    failed = [job for job, info in results.items() if info["result"] == "failure"]
    if not failed:
        raise SystemExit("Este paso requiere al menos un trabajo fallido.")
    repository = os.environ["GITHUB_REPOSITORY"]
    run_url = f'{os.environ["GITHUB_SERVER_URL"]}/{repository}/actions/runs/{os.environ["GITHUB_RUN_ID"]}'
    payload = {
        "content": f"CI falló en {repository}. Trabajos: {', '.join(failed)}.\n{run_url}",
        "allowed_mentions": {"parse": []},
    }
    webhook = os.environ.get("DISCORD_CI_WEBHOOK")
    if not webhook:
        print("Sin destino Discord para esta ejecución. Se usa un receptor local de prueba.")
        verify_local(payload)
        return

    destination = urlsplit(webhook)
    if (destination.scheme, destination.netloc) != ("https", "discord.com") or not destination.path.startswith("/api/webhooks/"):
        raise SystemExit("DISCORD_CI_WEBHOOK debe ser un webhook HTTPS de discord.com.")
    print(f"Alerta de Discord enviada. HTTP {post(webhook, payload)}.")


if __name__ == "__main__":
    main()

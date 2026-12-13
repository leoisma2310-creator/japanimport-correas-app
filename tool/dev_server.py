"""Servidor local para probar la versión web de la app.

Sirve build/web y reenvía /_api/* al backend de Floot sin la cabecera Origin
(el preview de Floot rechaza peticiones de navegador de otros sitios; las apps
nativas de iOS/Android no tienen ese problema).

Uso:  python tool/dev_server.py https://<id>.sandbox.floot.app [puerto]
Luego compila con API_BASE_URL=http://localhost:<puerto>.
"""
import http.server
import sys
import urllib.error
import urllib.request
from pathlib import Path

BACKEND = sys.argv[1].rstrip("/")
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 5317
WEB = Path(__file__).resolve().parent.parent / "build" / "web"
HOP = {"connection", "keep-alive", "transfer-encoding", "content-encoding", "content-length", "server", "date"}


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=str(WEB), **kw)

    def _proxy(self):
        body = None
        if "Content-Length" in self.headers:
            body = self.rfile.read(int(self.headers["Content-Length"]))
        headers = {k: v for k, v in self.headers.items() if k.lower() in {"content-type", "x-api-key", "accept"}}
        req = urllib.request.Request(BACKEND + self.path, data=body, headers=headers, method=self.command)
        try:
            res = urllib.request.urlopen(req, timeout=60)
            status, data, rh = res.status, res.read(), res.headers
        except urllib.error.HTTPError as e:
            status, data, rh = e.code, e.read(), e.headers
        self.send_response(status)
        for k, v in rh.items():
            if k.lower() not in HOP:
                self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path.startswith("/_api/"):
            return self._proxy()
        return super().do_GET()

    def do_POST(self):
        if self.path.startswith("/_api/"):
            return self._proxy()
        self.send_error(405)


if __name__ == "__main__":
    print(f"App web en http://127.0.0.1:{PORT}  ->  API {BACKEND}", flush=True)
    http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()

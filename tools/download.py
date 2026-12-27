"""Serve only the standalone Windows release on the owner's private preview."""
import re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

exe = Path(__file__).resolve().parents[1] / "build" / "Droub-DZ.exe"


class Download(BaseHTTPRequestHandler):
    def do_HEAD(self):
        self.serve(False)

    def do_GET(self):
        self.serve(True)

    def serve(self, body):
        if urlsplit(self.path).path not in ("/", "/Droub-DZ.exe") or not exe.is_file():
            self.send_error(404)
            return
        with exe.open("rb") as stream:
            size = exe.stat().st_size
            start, end = 0, size - 1
            part = re.fullmatch(r"bytes=(\d+)-(\d*)", self.headers.get("Range", ""))
            if part:
                start = int(part[1])
                end = min(int(part[2] or end), end)
                if start > end:
                    self.send_error(416)
                    return
            self.send_response(206 if part else 200)
            if part:
                self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Disposition", 'attachment; filename="Droub-DZ.exe"')
            self.send_header("Cache-Control", "private, no-store")
            self.send_header("Accept-Ranges", "bytes")
            self.send_header("Content-Length", str(end - start + 1))
            self.end_headers()
            if body:
                stream.seek(start)
                while stream.tell() <= end:
                    data = stream.read(min(262144, end + 1 - stream.tell()))
                    if not data:
                        break
                    self.wfile.write(data)


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 3000), Download).serve_forever()

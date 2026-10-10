#!/usr/bin/env python3
"""Serve the Magecraft review locally, with byte ranges for video seeking."""

import argparse
import mimetypes
import re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlsplit

WEB = Path(__file__).resolve().parent
ROOT = WEB.parents[2]
MEDIA_PATH = "/self_mods/dist/addons/tome-magecraft-0.10.0/review/"
MEDIA = ROOT / MEDIA_PATH.lstrip("/")
WEB_FILES = {"index.html", "styles.css", "app.js"}
MEDIA_FILES = {"combat.mp4", "fields.mp4", "warning.mp4", "chant.mp4", "actors.png", "field.png"}
WEB_PATH = "/docs/html/magecraft-review/"


def resolve_request(path):
    """Only publish the page's explicit assets, never the surrounding repo."""
    path = unquote(urlsplit(path).path)
    if path in ("/", WEB_PATH):
        base, name = WEB, "index.html"
    elif path.startswith(MEDIA_PATH) and path[len(MEDIA_PATH):] in MEDIA_FILES:
        base, name = MEDIA, path[len(MEDIA_PATH):]
    elif path.startswith(WEB_PATH) and path[len(WEB_PATH):] in WEB_FILES:
        base, name = WEB, path[len(WEB_PATH):]
    elif path.startswith("/") and path[1:] in WEB_FILES:
        base, name = WEB, path[1:]
    else:
        return None
    file = (base / name).resolve()
    if file.parent != base.resolve() or not file.is_file():
        return None
    return file


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.serve(head=False)

    def do_HEAD(self):
        self.serve(head=True)

    def invalid_range(self, size):
        self.send_response(416)
        self.send_header("Content-Range", f"bytes */{size}")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def serve(self, head):
        file = resolve_request(self.path)
        if file is None:
            self.send_error(404)
            return
        size = file.stat().st_size
        start, end, code = 0, size - 1, 200
        value = self.headers.get("Range")
        if value:
            match = re.fullmatch(r"bytes=(\d*)-(\d*)", value)
            if not match or not any(match.groups()) or size == 0:
                self.invalid_range(size)
                return
            lo, hi = match.groups()
            if lo:
                start = int(lo)
                end = min(int(hi) if hi else end, end)
            else:
                length = int(hi)
                if length == 0:
                    self.invalid_range(size)
                    return
                start = max(0, size - length)
            if start > end or start >= size:
                self.invalid_range(size)
                return
            code = 206
        self.send_response(code)
        self.send_header("Content-Type", mimetypes.guess_type(file.name)[0] or "application/octet-stream")
        self.send_header("Content-Length", str(end - start + 1))
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Cache-Control", "no-cache")
        self.send_header("X-Content-Type-Options", "nosniff")
        if code == 206:
            self.send_header("Content-Range", f"bytes {start}-{end}/{size}")
        self.end_headers()
        if head:
            return
        with file.open("rb") as source:
            source.seek(start)
            left = end - start + 1
            while left:
                chunk = source.read(min(65536, left))
                if not chunk:
                    break
                try:
                    self.wfile.write(chunk)
                except (BrokenPipeError, ConnectionResetError):
                    break
                left -= len(chunk)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8321, help="localhost port (default: 8321)")
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error("--port must be between 1 and 65535")
    server = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    print(f"Magecraft review: http://127.0.0.1:{args.port}/", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()

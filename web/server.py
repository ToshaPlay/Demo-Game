#!/usr/bin/env python3
"""Lightweight HTTP server serving web/ and mapping /projekt/ to ../Projekt/."""

import http.server
import mimetypes
import os
import posixpath
import socketserver
import urllib.parse

WEB_ROOT = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.dirname(WEB_ROOT)
PROJEKT_ROOT = os.path.join(REPO_ROOT, "Projekt")
PORT = int(os.environ.get("PORT", "8000"))

mimetypes.add_type("audio/wav", ".wav")
mimetypes.add_type("audio/mpeg", ".mp3")
mimetypes.add_type("application/json", ".json")
mimetypes.add_type("application/javascript", ".js")
mimetypes.add_type("image/png", ".png")
mimetypes.add_type("video/webm", ".webm")
mimetypes.add_type("video/mp4", ".mp4")
mimetypes.add_type("video/ogg", ".ogv")


class GameHandler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        parsed = urllib.parse.urlparse(path).path
        parsed = posixpath.normpath(urllib.parse.unquote(parsed))
        if parsed.startswith("/projekt/"):
            rel = parsed[len("/projekt/"):].lstrip("/")
            full = os.path.realpath(os.path.join(PROJEKT_ROOT, rel))
            if full.startswith(os.path.realpath(PROJEKT_ROOT)):
                return full
            return os.path.join(WEB_ROOT, "__forbidden__")
        rel = parsed.lstrip("/")
        if rel == "":
            rel = "index.html"
        full = os.path.realpath(os.path.join(WEB_ROOT, rel))
        if full.startswith(os.path.realpath(WEB_ROOT)):
            return full
        return os.path.join(WEB_ROOT, "__forbidden__")

    def send_head(self):
        path = self.translate_path(self.path)
        if not os.path.isfile(path):
            return super().send_head()
        rng = self.headers.get("Range")
        if not rng or not rng.startswith("bytes="):
            return super().send_head()
        try:
            file_size = os.path.getsize(path)
            part = rng[6:].split(",")[0].strip()
            start_s, end_s = part.split("-", 1)
            if not start_s and not end_s:
                return super().send_head()
            if not start_s:
                suffix_len = int(end_s)
                if suffix_len <= 0:
                    self.send_error(416, "Requested Range Not Satisfiable")
                    return None
                start = max(0, file_size - suffix_len)
                end = file_size - 1
            else:
                start = int(start_s)
                end = int(end_s) if end_s else file_size - 1
            end = min(end, file_size - 1)
            if start >= file_size or start < 0 or start > end:
                self.send_error(416, "Requested Range Not Satisfiable")
                return None
            length = end - start + 1
            ctype = self.guess_type(path)
            f = open(path, "rb")
            f.seek(start)
            self.send_response(206)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Range", f"bytes {start}-{end}/{file_size}")
            self.send_header("Content-Length", str(length))
            self.end_headers()
            self._range_remaining = length
            return f
        except Exception:
            return super().send_head()

    def copyfile(self, source, outputfile):
        rem = getattr(self, "_range_remaining", None)
        self._range_remaining = None
        try:
            if rem is None:
                return super().copyfile(source, outputfile)
            bufsize = 64 * 1024
            while rem > 0:
                chunk = source.read(min(bufsize, rem))
                if not chunk:
                    break
                outputfile.write(chunk)
                rem -= len(chunk)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def end_headers(self):
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, format, *args):
        pass


class ThreadedServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    allow_reuse_address = True
    daemon_threads = True


if __name__ == "__main__":
    with ThreadedServer(("0.0.0.0", PORT), GameHandler) as httpd:
        print(f"Serving Апельсиновый Прыжок at http://0.0.0.0:{PORT}", flush=True)
        httpd.serve_forever()

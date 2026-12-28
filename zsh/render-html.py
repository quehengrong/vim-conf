#!/usr/bin/env python3
"""Render the first viewport of local HTML, returning a cached PNG path."""
import hashlib
import json
import mimetypes
import os
from pathlib import Path
import signal
import sys
import tempfile
from urllib.parse import quote, unquote, urlsplit


def fingerprint(path):
    try:
        info = path.stat()
        return [info.st_mtime_ns, info.st_size, info.st_ino]
    except OSError:
        return None


def render(source):
    source = source.resolve(strict=True)
    if not source.is_file():
        raise ValueError("Expected a regular HTML file")
    root = source.parent
    cache = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache"))
    cache = cache / "vim-conf-zsh" / "previews"
    cache.mkdir(mode=0o700, parents=True, exist_ok=True)
    key = "html-" + hashlib.sha256(os.fsencode(source)).hexdigest()
    image, manifest = cache / (key + ".png"), cache / (key + ".json")
    version = [1, fingerprint(Path(__file__))]
    try:
        saved = json.loads(manifest.read_text())
        if (image.is_file() and image.stat().st_size and saved["version"] == version
                and str(source) in saved["dependencies"]
                and all(fingerprint(Path(p)) == info
                        for p, info in saved["dependencies"].items())):
            return image
    except (OSError, ValueError, KeyError, TypeError):
        pass

    # This private runtime uses a managed headless Chromium, never a user profile.
    os.environ["PLAYWRIGHT_BROWSERS_PATH"] = str(Path(sys.prefix) / "browsers")
    from playwright.sync_api import sync_playwright

    dependencies = {str(source): fingerprint(source)}

    def serve_local(route):
        url = urlsplit(route.request.url)
        if url.scheme != "https" or url.netloc != "zsh-preview.invalid":
            route.abort()
            return
        path = (root / unquote(url.path).lstrip("/")).resolve()
        if not path.is_relative_to(root):
            route.abort()
            return
        dependencies[str(path)] = fingerprint(path)
        if not path.is_file():
            route.fulfill(status=404, body="")
            return
        kind = mimetypes.guess_type(path)[0] or "application/octet-stream"
        route.fulfill(body=path.read_bytes(), content_type=kind)

    with tempfile.TemporaryDirectory(prefix=".html-render-", dir=cache) as tmp:
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(headless=True, timeout=8000)
            try:
                context = browser.new_context(
                    viewport={"width": 1200, "height": 900},
                    device_scale_factor=1,
                    java_script_enabled=False,
                    service_workers="block",
                    accept_downloads=False,
                    offline=True,
                )
                context.route("**/*", serve_local)
                page = context.new_page()
                page.goto("https://zsh-preview.invalid/" + quote(source.name),
                          wait_until="load", timeout=5000)
                page.screenshot(path=str(Path(tmp) / "page.png"),
                                animations="disabled", timeout=5000)
            finally:
                browser.close()
        (Path(tmp) / "manifest.json").write_text(json.dumps({
            "version": version, "dependencies": dependencies,
        }))
        os.replace(Path(tmp) / "page.png", image)
        os.replace(Path(tmp) / "manifest.json", manifest)
    return image


if __name__ == "__main__":
    os.umask(0o077)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    try:
        if len(sys.argv) != 2:
            raise ValueError("Usage: render-html.py FILE")
        print(render(Path(sys.argv[1])))
    except Exception as error:
        print(f"HTML preview unavailable: {error}", file=sys.stderr)
        sys.exit(1)

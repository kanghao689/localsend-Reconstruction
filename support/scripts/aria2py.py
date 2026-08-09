#!/usr/bin/env python3
"""
aria2-style multi-connection HTTP downloader.
Uses HTTP Range requests + thread pool to emulate `aria2c -x <N> -s <N>`.
Supports resume via temp file.
"""
import os
import sys
import time
import threading
from pathlib import Path
from urllib.parse import urlparse
from concurrent.futures import ThreadPoolExecutor, as_completed

import requests

UA = "Mozilla/5.0 (aria2-style python client)"


def content_length(url: str) -> int:
    r = requests.head(url, headers={"User-Agent": UA}, allow_redirects=True, timeout=30)
    r.raise_for_status()
    cl = r.headers.get("Content-Length")
    if cl is None:
        raise RuntimeError("Server did not return Content-Length; range download impossible")
    return int(cl)


def download_segment(url: str, dst: str, start: int, end: int, worker_id: int, progress: dict, lock: threading.Lock):
    part_path = f"{dst}.{worker_id:04d}.part"
    headers = {"User-Agent": UA, "Range": f"bytes={start}-{end}"}
    expected = end - start + 1
    have = 0
    if os.path.exists(part_path):
        have = os.path.getsize(part_path)
        if have == expected:
            with lock:
                progress["done"] += expected
            return worker_id, expected
        if have < expected:
            headers["Range"] = f"bytes={start + have}-{end}"
        else:
            os.remove(part_path)
            have = 0

    mode = "ab" if have > 0 else "wb"
    try:
        with requests.get(url, headers=headers, stream=True, timeout=120) as r:
            r.raise_for_status()
            with open(part_path, mode) as f:
                for chunk in r.iter_content(chunk_size=512 * 1024):
                    if not chunk:
                        continue
                    f.write(chunk)
                    have += len(chunk)
                    with lock:
                        progress["done"] += len(chunk)
    except Exception as e:
        with lock:
            progress["errors"].append((worker_id, repr(e)))
        raise
    return worker_id, have


def merge_parts(dst: str, n_workers: int):
    parts = [f"{dst}.{i:04d}.part" for i in range(n_workers)]
    parts = [p for p in parts if os.path.exists(p)]
    parts.sort()
    with open(dst, "wb") as out:
        for p in parts:
            with open(p, "rb") as f:
                while True:
                    buf = f.read(8 * 1024 * 1024)
                    if not buf:
                        break
                    out.write(buf)
            os.remove(p)


def main():
    if len(sys.argv) < 3:
        print(f"Usage: {sys.argv[0]} <URL> <OUTPUT_PATH> [connections=8]")
        sys.exit(1)
    url = sys.argv[1]
    out = sys.argv[2]
    n = int(sys.argv[3]) if len(sys.argv) > 3 else 16
    n = max(1, min(n, 64))

    print(f"[aria2py] {urlparse(url).netloc}  C={n}")
    total = content_length(url)
    print(f"[aria2py] size: {total/1024/1024:.2f} MB  -> {out}")

    seg_size = (total + n - 1) // n
    segments = []
    for i in range(n):
        s = i * seg_size
        e = min(s + seg_size - 1, total - 1)
        if s <= e:
            segments.append((s, e))
    actual_workers = len(segments)

    progress = {"done": 0, "errors": []}
    lock = threading.Lock()

    # Account for already-existing complete parts (resume)
    for i, (s, e) in enumerate(segments):
        pp = f"{out}.{i:04d}.part"
        expected = e - s + 1
        if os.path.exists(pp) and os.path.getsize(pp) == expected:
            progress["done"] += expected

    start_t = time.time()

    def reporter():
        last_done = 0
        while True:
            with lock:
                done = progress["done"]
                errs = list(progress["errors"])
            pct = done / total * 100 if total else 0
            elapsed = time.time() - start_t
            speed = (done - last_done) / 2 if elapsed > 0 else 0  # instant
            avg_speed = done / elapsed if elapsed > 0 else 0
            eta = (total - done) / avg_speed if avg_speed > 0 else 0
            bar = "█" * int(pct / 2) + "░" * (50 - int(pct / 2))
            err_tag = f"  ERR={len(errs)}" if errs else ""
            sys.stdout.write(
                f"\r[aria2py] |{bar}| {pct:5.1f}%  "
                f"{done/1024/1024:7.2f}/{total/1024/1024:.2f} MB  "
                f"⚡{speed/1024:7.1f} KB/s  avg {avg_speed/1024:6.1f} KB/s  "
                f"ETA {eta:>5.0f}s{err_tag}     "
            )
            sys.stdout.flush()
            last_done = done
            if done >= total:
                break
            time.sleep(2)

    t_rep = threading.Thread(target=reporter, daemon=True)
    t_rep.start()

    ok = True
    with ThreadPoolExecutor(max_workers=actual_workers) as ex:
        futs = {
            ex.submit(download_segment, url, out, s, e, i, progress, lock): i
            for i, (s, e) in enumerate(segments)
        }
        for fut in as_completed(futs):
            try:
                fut.result()
            except Exception as e:
                ok = False

    t_rep.join()
    print()

    if not ok or progress["errors"]:
        print(f"[aria2py] FAILED — {len(progress['errors'])} segments errored.")
        for wid, e in progress["errors"][:5]:
            print(f"   seg {wid}: {e}")
        print("  Tip: rerun to resume from existing .part files.")
        sys.exit(2)

    print("[aria2py] Merging segments...")
    merge_parts(out, actual_workers)
    final = os.path.getsize(out)
    if final != total:
        print(f"[aria2py] ERROR final size mismatch: {final} != {total}")
        sys.exit(3)
    elapsed = time.time() - start_t
    print(f"[aria2py] OK  {final/1024/1024:.2f} MB  avg {(final/elapsed)/1024:.1f} KB/s  in {elapsed:.1f}s")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""分段 + 断点续传下载器（仅用 Python 标准库）。

用途：应对 DevEco Studio 等大文件单连接下载卡死/掉速。把文件切成多个 Range 分片，由固定数量的
工作线程连续领取任务（不会因为某个慢分片阻塞整批），每个分片独立重试并落盘到 <output>.part.N；
中断后重跑同一命令会从每个分片已有字节继续。

用法：
  python resumable-download.py <url> <输出文件> [--workers 8] [--chunk-mb 8] [--sha256 <hex>]
                               [--header "Referer: https://developer.huawei.com/..."] [--header "Cookie: ..."]

说明：
- 需要服务器支持 Range（华为 dbankcdn/对象存储都支持）；不支持时自动退化为单流下载。
- 如果服务器更换了文件（ETag/Last-Modified/大小变化），会自动丢弃旧分片重新下载。
- 下载链接如果有时效签名，过期后重试无法恢复，需要换一条新链接再运行（已有分片会继续复用）。
"""
import argparse
import hashlib
import json
import os
import queue
import sys
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path


def human(n):
    for unit in ("B", "KB", "MB", "GB"):
        if abs(n) < 1024 or unit == "GB":
            return f"{n:.1f} {unit}" if unit != "B" else f"{int(n)} B"
        n /= 1024


def build_headers(extra):
    headers = {
        "User-Agent": (
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
            "(KHTML, like Gecko) Chrome/131.0 Safari/537.36"
        ),
        "Accept": "*/*",
        "Accept-Encoding": "identity",
    }
    for item in extra or []:
        if ":" in item:
            k, v = item.split(":", 1)
            headers[k.strip()] = v.strip()
    return headers


def probe(url, headers):
    """返回 (size, supports_range, etag, last_modified)。先发 Range 0-0 探测。"""
    req = urllib.request.Request(url, headers={**headers, "Range": "bytes=0-0"})
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            status = resp.status
            content_range = resp.headers.get("Content-Range", "")
            total = None
            if "/" in content_range:
                total_str = content_range.rsplit("/", 1)[1].strip()
                if total_str.isdigit():
                    total = int(total_str)
            if status == 206 and total is not None:
                return total, True, resp.headers.get("ETag"), resp.headers.get("Last-Modified")
    except urllib.error.HTTPError as e:
        if e.code not in (405, 416, 501):
            raise
    size = None
    accepts_range = False
    etag = None
    last_mod = None
    try:
        req = urllib.request.Request(url, method="HEAD", headers=headers)
        with urllib.request.urlopen(req, timeout=30) as resp:
            length = resp.headers.get("Content-Length")
            size = int(length) if length and length.isdigit() else None
            accepts_range = resp.headers.get("Accept-Ranges", "").lower() == "bytes"
            etag = resp.headers.get("ETag")
            last_mod = resp.headers.get("Last-Modified")
    except Exception:
        pass
    return size, accepts_range, etag, last_mod


def part_path(out: Path, index: int) -> Path:
    return out.with_name(out.name + f".part.{index:03d}")


def download_single(url, headers, out: Path):
    print("[单流] 服务器不支持分段，使用单连接下载；断线需重新开始。", flush=True)
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=60) as resp, open(out, "wb") as fp:
        total = int(resp.headers.get("Content-Length") or 0)
        got = 0
        last_report = time.time()
        while True:
            buf = resp.read(256 * 1024)
            if not buf:
                break
            fp.write(buf)
            got += len(buf)
            if time.time() - last_report > 2:
                if total:
                    print(f"\r  {human(got)} / {human(total)} ({got * 100 / total:.1f}%)", end="", flush=True)
                else:
                    print(f"\r  {human(got)}", end="", flush=True)
                last_report = time.time()
    print()
    return out.stat().st_size


def main():
    ap = argparse.ArgumentParser(description="分段断点续传下载器")
    ap.add_argument("url")
    ap.add_argument("output")
    ap.add_argument("--workers", type=int, default=8)
    ap.add_argument("--chunk-mb", type=int, default=8, help="单分片大小（MB），默认 8")
    ap.add_argument("--sha256", default="", help="可选：下载完成后校验 SHA-256")
    ap.add_argument("--header", action="append", default=[], help="额外请求头，可重复")
    ap.add_argument("--max-retries", type=int, default=0, help="每个分片最大重试次数，0=无限")
    ap.add_argument("--retry-wait", type=float, default=2.0)
    args = ap.parse_args()

    out = Path(args.output).expanduser().resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    headers = build_headers(args.header)

    size, supports_range, etag, last_mod = probe(args.url, headers)
    if size is None:
        print("无法获取 Content-Length，退化为单流下载。")
        got = download_single(args.url, headers, out)
        print(f"完成：{out}（{human(got)}）")
        return

    if not supports_range:
        print("检测到服务器不支持 Range 分段。")
        if out.exists() and out.stat().st_size == size:
            print(f"目标文件已存在且大小一致：{out}（{human(size)}）")
            return
        got = download_single(args.url, headers, out)
        print(f"完成：{out}（{human(got)}）")
        return

    meta_path = out.with_name(out.name + ".meta.json")
    meta = {"url": args.url, "size": size, "etag": etag, "last_modified": last_mod}
    if meta_path.exists():
        try:
            old = json.loads(meta_path.read_text(encoding="utf-8"))
        except Exception:
            old = {}
        same = (
            old.get("size") == size
            and old.get("etag") == etag
            and old.get("last_modified") == last_mod
        )
        if not same:
            print("远端文件信息变化，清理旧分片重新下载。", flush=True)
            for p in out.parent.glob(out.name + ".part.*"):
                p.unlink(missing_ok=True)
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, indent=2), encoding="utf-8")

    if out.exists() and out.stat().st_size == size and not list(out.parent.glob(out.name + ".part.*")):
        print(f"目标文件已完整存在：{out}（{human(size)}）")
        return

    chunk_bytes = args.chunk_mb * 1024 * 1024
    count = (size + chunk_bytes - 1) // chunk_bytes
    chunk = (size + count - 1) // count
    ranges = []
    for i in range(count):
        start = i * chunk
        end = min(size - 1, (i + 1) * chunk - 1)
        if start <= end:
            ranges.append((i, start, end))
    print(f"文件大小 {human(size)}（{size} 字节），{len(ranges)} 个分片，{args.workers} 并发。", flush=True)
    print(f"输出：{out}", flush=True)

    stop = threading.Event()
    fatal = []
    lock = threading.Lock()
    work = queue.Queue()
    for item in ranges:
        work.put(item)
    retry_events = {i: 0 for i, _, _ in ranges}

    def worker():
        while not stop.is_set():
            try:
                index, start, end = work.get_nowait()
            except queue.Empty:
                return
            pf = part_path(out, index)
            want = end - start + 1
            retries = 0
            auth_failures = 0
            while not stop.is_set():
                have = pf.stat().st_size if pf.exists() else 0
                if have > want:
                    pf.unlink()
                    have = 0
                if have == want:
                    break
                offset = start + have
                req = urllib.request.Request(
                    args.url, headers={**headers, "Range": f"bytes={offset}-{end}"}
                )
                try:
                    with urllib.request.urlopen(req, timeout=30) as resp:
                        if resp.status != 206:
                            raise RuntimeError(f"服务器返回 {resp.status}（期望 206），可能不支持分段")
                        cr = resp.headers.get("Content-Range", "")
                        if not cr.startswith(f"bytes {offset}-"):
                            raise RuntimeError(f"Content-Range 不匹配: {cr}")
                        with open(pf, "ab") as fp:
                            while True:
                                if stop.is_set():
                                    return
                                buf = resp.read(256 * 1024)
                                if not buf:
                                    break
                                fp.write(buf)
                    retries = 0
                    auth_failures = 0
                except urllib.error.HTTPError as e:
                    if stop.is_set():
                        return
                    if e.code in (401, 403, 410):
                        auth_failures += 1
                        if auth_failures >= 3:
                            with lock:
                                fatal.append(f"分片 {index} 鉴权失败 HTTP {e.code}，下载链接可能已过期，请重新复制链接后再运行。")
                            stop.set()
                            return
                    retries += 1
                    with lock:
                        print(f"\n[分片 {index}] HTTP 错误（第 {retries} 次）：{e}", flush=True)
                    if args.max_retries and retries > args.max_retries:
                        with lock:
                            fatal.append(f"分片 {index} 超过重试次数: {e}")
                        stop.set()
                        return
                    time.sleep(min(args.retry_wait * (1 + min(retries, 6) * 0.5), 15))
                except Exception as e:
                    if stop.is_set():
                        return
                    retries += 1
                    with lock:
                        print(f"\n[分片 {index}] 出错（第 {retries} 次）：{e}", flush=True)
                    if args.max_retries and retries > args.max_retries:
                        with lock:
                            fatal.append(f"分片 {index} 超过重试次数: {e}")
                        stop.set()
                        return
                    time.sleep(min(args.retry_wait * (1 + min(retries, 6) * 0.5), 15))
            work.task_done()

    threads = [
        threading.Thread(target=worker, daemon=True)
        for _ in range(min(args.workers, len(ranges)))
    ]
    for t in threads:
        t.start()

    started = time.time()
    last_report = 0.0
    while any(t.is_alive() for t in threads):
        time.sleep(1)
        now = time.time()
        if now - last_report >= 2:
            done_bytes = 0
            for i, s, e in ranges:
                pf = part_path(out, i)
                if pf.exists():
                    done_bytes += min(pf.stat().st_size, e - s + 1)
            elapsed = max(now - started, 0.1)
            speed = done_bytes / elapsed
            pct = done_bytes * 100 / size
            print(
                f"\r  {human(done_bytes)} / {human(size)} ({pct:.1f}%)  {human(speed)}/s  ",
                end="",
                flush=True,
            )
            last_report = now
    print(flush=True)

    if stop.is_set():
        print("已中止：" + (fatal[0] if fatal else "收到停止信号"), flush=True)
        sys.exit(1)

    for i, s, e in ranges:
        pf = part_path(out, i)
        want = e - s + 1
        got = pf.stat().st_size if pf.exists() else 0
        if got != want:
            print(f"分片 {i} 大小不符：{got}/{want}", flush=True)
            sys.exit(1)

    print("合并分片 ...", flush=True)
    tmp_out = out.with_name(out.name + ".assembling")
    with open(tmp_out, "wb") as dst:
        for i, s, e in ranges:
            pf = part_path(out, i)
            with open(pf, "rb") as src:
                while True:
                    buf = src.read(4 * 1024 * 1024)
                    if not buf:
                        break
                    dst.write(buf)
    if tmp_out.stat().st_size != size:
        print(f"合并后大小不符：{tmp_out.stat().st_size} != {size}")
        sys.exit(1)
    os.replace(tmp_out, out)
    for i, _, _ in ranges:
        part_path(out, i).unlink(missing_ok=True)
    meta_path.unlink(missing_ok=True)

    if args.sha256:
        print("计算 SHA-256 ...", flush=True)
        h = hashlib.sha256()
        with open(out, "rb") as fp:
            for block in iter(lambda: fp.read(8 * 1024 * 1024), b""):
                h.update(block)
        actual = h.hexdigest()
        if actual.lower() != args.sha256.lower():
            print(f"SHA-256 不匹配！\n  期望：{args.sha256}\n  实际：{actual}")
            sys.exit(1)
        print(f"SHA-256 OK: {actual}", flush=True)

    print(f"完成：{out}（{human(out.stat().st_size)}）", flush=True)


if __name__ == "__main__":
    main()

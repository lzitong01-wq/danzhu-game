#!/usr/bin/env python3
"""从 Godot 导出模板 tpz 中只提取 Android 模板，避免下载完整的 1.2GB。

原理：zip 的中央目录在文件末尾。用支持 HTTP Range 的远程文件对象包住
      zipfile，就能只读取需要的条目，其余字节完全不下载。

实测（Godot 4.6.3）：完整 tpz 1198 MB → 实际下载 415 MB。

用法：
    python tools/extract_android_templates.py
    python tools/extract_android_templates.py --version 4.6.3
    python tools/extract_android_templates.py --version 4.6.3 --proxy http://127.0.0.1:7890

依赖：Python 3.8+，无需第三方库。
输出：%APPDATA%/Godot/export_templates/<版本>.stable/android_{debug,release}.apk
"""

import argparse
import io
import os
import sys
import urllib.request
import zipfile

DEFAULT_VERSION = "4.6.3"
URL_TMPL = (
    "https://github.com/godotengine/godot/releases/download/"
    "{v}-stable/Godot_v{v}-stable_export_templates.tpz"
)

# android_source.zip 只有用 gradle 构建时才需要，但一起拿更省事
WANTED = [
    "templates/android_debug.apk",
    "templates/android_release.apk",
    "templates/android_source.zip",
    "templates/version.txt",
]


class RangeFile(io.RawIOBase):
    """只读、可 seek 的远程文件，按需发 Range 请求"""

    def __init__(self, url, opener):
        self.url = url
        self.opener = opener
        self.pos = 0
        self.downloaded = 0
        req = urllib.request.Request(url, method="HEAD")
        with opener.open(req, timeout=60) as r:
            self.size = int(r.headers["Content-Length"])

    def readable(self):
        return True

    def seekable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, offset, whence=0):
        if whence == 0:
            self.pos = offset
        elif whence == 1:
            self.pos += offset
        elif whence == 2:
            self.pos = self.size + offset
        return self.pos

    def read(self, size=-1):
        if size < 0:
            size = self.size - self.pos
        if size == 0 or self.pos >= self.size:
            return b""
        end = min(self.pos + size, self.size) - 1
        req = urllib.request.Request(self.url)
        req.add_header("Range", f"bytes={self.pos}-{end}")
        with self.opener.open(req, timeout=300) as r:
            data = r.read()
        self.pos += len(data)
        self.downloaded += len(data)
        return data

    def readinto(self, b):
        data = self.read(len(b))
        b[: len(data)] = data
        return len(data)


def default_dst(version):
    appdata = os.environ.get("APPDATA")
    if not appdata:
        appdata = os.path.expanduser("~/.local/share")
    return os.path.join(appdata, "Godot", "export_templates", f"{version}.stable")


def main():
    ap = argparse.ArgumentParser(description="只下载 Godot 导出模板里的 Android 部分")
    ap.add_argument("--version", default=DEFAULT_VERSION, help="Godot 版本，如 4.6.3")
    ap.add_argument("--proxy", default="", help="HTTP 代理，如 http://127.0.0.1:7890")
    ap.add_argument(
        "--out",
        default="",
        help="输出目录（默认 %%APPDATA%%/Godot/export_templates/<版本>.stable）",
    )
    args = ap.parse_args()

    url = URL_TMPL.format(v=args.version)
    dst = args.out or default_dst(args.version)

    handlers = []
    if args.proxy:
        handlers.append(
            urllib.request.ProxyHandler({"http": args.proxy, "https": args.proxy})
        )
    else:
        # 默认不走系统代理：GitHub 下载不稳时显式传 --proxy 更可控
        handlers.append(urllib.request.ProxyHandler({}))
    opener = urllib.request.build_opener(*handlers)

    print(f"版本: {args.version}")
    print(f"来源: {url}")
    print(f"输出: {dst}")
    print("连接中…")

    try:
        rf = RangeFile(url, opener)
    except Exception as e:
        print(f"FAIL 无法访问模板包: {type(e).__name__}: {e}")
        print("提示：GitHub 下载不稳时可以加 --proxy http://127.0.0.1:7890")
        return 1

    print(f"模板包大小: {rf.size:,} 字节 ({rf.size / 1024 / 1024:.0f} MB)")

    zf = zipfile.ZipFile(io.BufferedReader(rf, buffer_size=1 << 20))
    names = set(zf.namelist())
    print(f"包内条目: {len(names)}")

    found = []
    for want in WANTED:
        if want in names:
            info = zf.getinfo(want)
            found.append((want, info.file_size))
            print(f"  找到 {want}  ({info.file_size:,} 字节)")
        else:
            print(f"  跳过 {want}（包内没有）")

    if not any(n.endswith(".apk") for n, _ in found):
        print("FAIL 包内没有 android apk 模板")
        return 1

    os.makedirs(dst, exist_ok=True)
    total = 0
    for name, _size in found:
        out_name = os.path.basename(name)
        out_path = os.path.join(dst, out_name)
        print(f"提取 {out_name} …")
        data = zf.read(name)
        with open(out_path, "wb") as f:
            f.write(data)
        total += len(data)
        print(f"  → {out_path} ({len(data):,} 字节)")

    print()
    print(f"实际下载: {rf.downloaded:,} 字节 ({rf.downloaded / 1024 / 1024:.1f} MB)")
    print(f"提取总量: {total:,} 字节 ({total / 1024 / 1024:.1f} MB)")
    print("完成。现在可以在 Godot 里导出 Android 了。")
    return 0


if __name__ == "__main__":
    sys.exit(main())

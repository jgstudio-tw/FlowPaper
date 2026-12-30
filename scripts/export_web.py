#!/usr/bin/env python3
"""由 Mac 版的場景與翻譯產生 Windows 版的 windows/web/scenes.js 與 windows/web/i18n.json。

修改 Scenes.swift、Localizable.strings 或 windows/strings.json 後要重新執行。
加上 --check 只檢查產生的檔案是否為最新。
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
WEB = ROOT / "windows/web"
LANGUAGES = ["zh-Hans", "en", "ja", "ko", "es", "fr", "de"]


def scenes():
    source = (ROOT / "Sources/JGLiveWallpaperCore/Scenes.swift").read_text("utf-8")

    def literal(name):
        text = re.search(rf'static let {name} = """\n(.*?)\n    """', source, re.S).group(1)
        text = re.sub(r"^    ", "", text, flags=re.M)
        # Metal 與 GLSL 的差異只有 static 與向量型別名稱
        return re.sub(r"\bfloat([234])\b", r"vec\1", re.sub(r"\bstatic ", "", text))

    listed = re.findall(r'WallpaperScene\(id: "(\w+)", name: "([^"]+)", body: (\w+)\)', source)
    data = {
        "shared": literal("header").split("// SHARED\n")[1],
        "list": [{"id": i, "name": n, "source": literal(b)} for i, n, b in listed],
    }
    return "// 由 scripts/export_web.py 產生，請勿手動修改。\nconst SCENES = " + \
        json.dumps(data, ensure_ascii=False, indent=1) + ";\n"


def strings():
    result = {}
    for language in ["zh-Hant", *LANGUAGES]:
        text = (ROOT / f"Resources/{language}.lproj/Localizable.strings").read_text("utf-8")
        result[language] = dict(re.findall(r'^"([^"]*)" = "([^"]+)";$', text, re.M))
    for key, values in json.loads((ROOT / "windows/strings.json").read_text("utf-8")).items():
        result["zh-Hant"][key] = key
        for language, value in zip(LANGUAGES, values, strict=True):
            result[language][key] = value
    return json.dumps(result, ensure_ascii=False, indent=1) + "\n"


stale = False
for name, content in {"scenes.js": scenes(), "i18n.json": strings()}.items():
    path = WEB / name
    if "--check" in sys.argv:
        if not path.exists() or path.read_text("utf-8") != content:
            print(f"{path.relative_to(ROOT)} 已過期，請執行 scripts/export_web.py")
            stale = True
    else:
        path.write_text(content, "utf-8", newline="\n")
sys.exit(stale)

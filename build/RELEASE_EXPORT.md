# Android APK 导出说明

> Godot 4.6.3 · 项目《！？珠珠？！》
> 最后验证：2026-11-30，成功产出 **release 签名 APK**（v1.13.0）

## 0. 当前产物

| 项目 | 值 |
| --- | --- |
| APK | `build/zhuzhu-fate.apk` |
| 大小 | 42,945,269 字节（40.95 MB） |
| SHA256 | `7adafe4bd87a361fd5014018bce01687e70cf1602d64d809bf631684fe002730` |
| 包名 | `com.fatezhuzhu.game` |
| versionCode / versionName | 1130 / 1.13.0 |
| 应用名 | ！？珠珠？！ |
| minSdk / targetSdk | 24 / 36 |
| 架构 | arm64-v8a（仅此一个） |
| 签名 | release keystore，APK Signature Scheme **v2 + v3** 通过 |
| 启动 Activity | `com.godot.game.GodotAppLauncher` |
| Release 附件名 | `zhuzhu-fate-v1.13.0.apk` |
| Windows 产物 | `build/windows/zhuzhu-fate.exe`（125.0 MB，pck 内嵌） |
| Windows 分发包 | `build/zhuzhu-fate-windows.zip`（50.3 MB） |

> SHA256 每次重新构建都会变（签名时间戳），以实际构建产物为准。

---

## 1. 环境要求（换机器重现看这里）

### 1.1 JDK 17

Godot 的 Android 导出必须用 **JDK 17**（不支持 21+，也不支持 8）。

- 下载：<https://mirrors.tuna.tsinghua.edu.cn/Adoptium/17/jdk/x64/windows/>
  文件名形如 `OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip`
- 解压到 `C:/Users/<用户名>/jdk-17`
- 配进 Godot：`编辑器 → 编辑器设置 → 导出 → Android → Java SDK Path`

本机实测版本：`Temurin 17.0.21.1+2`

### 1.2 Android SDK

只需三个组件，不用装 Android Studio：

```bash
# 1) 下载 commandline-tools（约 147 MB）
#    https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip
#    解压到 <SDK>/cmdline-tools/latest/

# 2) 接受许可
sdkmanager --licenses

# 3) 装组件
sdkmanager --install "platform-tools" "build-tools;34.0.0" "platforms;android-34"
```

装完的目录结构：

```
<SDK>/
  cmdline-tools/latest/bin/sdkmanager.bat
  build-tools/34.0.0/apksigner.bat  zipalign.exe  aapt.exe
  platform-tools/adb.exe
  platforms/android-34/
```

配进 Godot：`编辑器 → 编辑器设置 → 导出 → Android → Android SDK Path`

### 1.3 Godot 导出模板

导出模板必须和 Godot 版本严格对应（4.6.3 对 4.6.3）。

放在：`%APPDATA%\Godot\export_templates\4.6.3.stable\`

需要的文件：

| 文件 | 大小 | 必需 |
| --- | --- | --- |
| `android_debug.apk` | 119 MB | 是 |
| `android_release.apk` | 99 MB | 是 |
| `android_source.zip` | 201 MB | 仅 gradle 构建时需要 |
| `version.txt` | 内容 `4.6.3.stable` | 是 |

**不用下 1.2 GB 的完整 tpz**。仓库里带了脚本，用 HTTP Range 只读 zip 中央目录 + 目标条目，实测只下载 415 MB 就拿到三个 android 模板：

```bash
python tools/extract_android_templates.py --version 4.6.3 --proxy http://127.0.0.1:7890
```

脚本输出到 `%APPDATA%/Godot/export_templates/4.6.3.stable/`，只覆盖 android 相关文件，不动已有的 web 模板。

### 1.4 签名密钥

Godot 的 release keystore 从 **export preset** 读，不是编辑器设置。字段名：

```
keystore/release="<绝对路径>"
keystore/release_user="<alias>"
keystore/release_password="<密码>"
```

> ⚠️ 这三个字段是明文存在 `export_presets.cfg` 里的。
> **提交前必须把 `keystore/release_password` 清空**，否则密码会进 Git 历史。
> 本仓库当前就是空密码状态，本地导出时临时填回即可。

生成 keystore：

```bash
keytool -keyalg RSA -keysize 2048 -genkeypair \
  -alias zhuzhu -keypass <密码> \
  -keystore zhuzhu-release.keystore -storepass <密码> \
  -dname "CN=Zhuzhu Game, OU=Game Off 2026, O=Zhuzhu, L=Beijing, C=CN" \
  -validity 10950 -deststoretype pkcs12
```

**keystore 文件要长期保存**——同一应用的后续升级必须用同一个密钥，丢了就无法覆盖安装。

---

## 2. 导出命令

```bash
export JAVA_HOME="C:/Users/<用户名>/jdk-17"
export PATH="$JAVA_HOME/bin:$PATH"

godot --headless --path . --export-release "Android" build/zhuzhu-fate.apk
```

成功输出：

```
[  98% ] export | 正在签名发布 APK……
Signing binary using: ...apksigner.bat sign --verbose --ks ...
Signed
[ DONE ] export
```

`--export-debug` 则用 debug keystore，产出体积更大、性能更差，但不需要 release 密钥。

---

## 3. 踩坑记录

| 现象 | 原因 | 解决 |
| --- | --- | --- |
| `代码签名: 找不到发布密钥库，无法导出` | preset 里 `package/signed=true` 但没配 `keystore/release` | 补齐三个 keystore 字段 |
| preset 里根本没有 `keystore/*` 字段 | 老版本 Godot 创建的 preset，新字段缺失 | 手动插入，位置在 `package/show_as_launcher_app` 之后 |
| `keytool: command not found` | Git Bash 的 PATH 不认 `$JAVA_HOME/bin` | 用绝对路径 `"$JAVA_HOME/bin/keytool.exe"` |
| `sdkmanager` 找不到 | 它要求 `cmdline-tools/latest/` 这一层目录结构 | 解压后把 `cmdline-tools/` 整个移到 `latest/` |
| 导出模板只有 web_* | 之前只解压了 web 部分 | 用 Range 方案补 android 三个文件 |

---

## 4. 安装到手机

1. 手机「设置 → 安全 → 允许未知来源」
2. 传输 APK → 点击安装
3. 启动后自动横屏

仅支持 **arm64-v8a**。2019 年后的安卓手机基本都是这个架构。

---

## 5. 包内结构（Godot 4.6）

```
assets/
  project.binary          # 编译后的工程配置（含 config/version）
  _cl_<hash>/             # 导入后的资源（纹理、字体、音频）
lib/arm64-v8a/
  libgodot_android.so     # Godot 运行时
  libc++_shared.so
classes.dex
AndroidManifest.xml
resources.arsc
```

验证版本号：

```python
import zipfile, re
with zipfile.ZipFile("zhuzhu-fate.apk") as z:
    d = z.read("assets/project.binary")
strs = [s.decode("ascii", "ignore") for s in re.findall(rb"[ -~]{4,}", d)]
print([s for s in strs if re.fullmatch(r"\d+\.\d+\.\d+", s)])
```

验证签名：

```bash
apksigner verify --verbose zhuzhu-fate.apk
# 期望：Verifies / v2 scheme: true / v3 scheme: true
```

---

## 6. Windows 版导出

### 7.1 模板

导出模板目录需要两个文件：

| 文件 | 大小 |
| --- | --- |
| `windows_release_x86_64.exe` | 99.8 MB |
| `windows_debug_x86_64.exe` | 96.1 MB |

用 `tools/extract_android_templates.py` 的思路（HTTP Range 只读 zip 中央目录），
把 `WANTED` 换成这两个文件名即可，实测压缩包只下 66 MB。

### 7.2 预设

`export_presets.cfg` 里的 `[preset.3]`：

```ini
name="Windows"
platform="Windows Desktop"
export_path="build/windows/zhuzhu-fate.exe"

[preset.3.options]
binary_format/architecture="x86_64"
binary_format/embed_pck=true      # 单文件，pck 嵌进 exe
```

`embed_pck=true` 的好处是分发只需一个文件；代价是 exe 从 100 MB 涨到 125 MB。
若改 false，会产出 `exe + pck` 两个文件，必须放在同一目录。

### 7.3 导出

```bash
godot --headless --path . --export-release "Windows" build/windows/zhuzhu-fate.exe
```

### 7.4 验证

```bash
# headless 启动
./zhuzhu-fate.exe --headless --quit-after 100

# GUI 启动（会开窗口，200 帧后自动退出）
./zhuzhu-fate.exe --quit-after 200
```

正常输出包含引擎版本、渲染后端与存档读取日志，退出码 0。

> `--quit-after` 是强制退出，会打印 `ObjectDB instances leaked at exit` 与
> `1 resources still in use at exit` 两条警告，属正常现象，不影响运行。

### 7.5 打包

```python
import zipfile
with zipfile.ZipFile("build/zhuzhu-fate-windows.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    z.write("build/windows/zhuzhu-fate.exe", "zhuzhu-fate.exe")
```

125 MB → 50.3 MB（压缩率 40%）。

---

## 7. 已知限制

- 只有 arm64-v8a，32 位设备与 x86 模拟器装不上（如需支持，在 preset 里开 `architectures/armeabi-v7a` 重新导出）
- 使用自签 release 密钥，不是 Google Play 认可的正式分发密钥
- 未做 `zipalign` 之外的额外优化（Godot 导出流程已内置对齐）

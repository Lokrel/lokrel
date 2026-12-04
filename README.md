<div align="center">

# Lokrel

**A native macOS asset manager for local 3D printing model libraries.**  
**本地 3D 打印模型库的原生 macOS 资源管理器。**

Current version / 当前版本: `1.4.2`

[Download / 下载](#download--下载) · [Documentation / 文档](https://lokrel.github.io/lokrel/) · [Donate / 捐赠](#donate--捐赠)

</div>

**3D Print Asset Manager · 3D 打印模型资源管理器**

lokrel 用照片管理软件的方式整理 3D 打印模型。一个模型以及它的 3MF、STL、STEP、图片、PDF 和 README 会尽可能合并成一个项目，而不是散落成许多独立文件。

lokrel organizes 3D-printing models like a photo library. A model and its related 3MF, STL, STEP, image, PDF, and README files are presented as one project whenever possible.

---

## Download / 下载

### System Requirements / 系统需求

- macOS 14 Sonoma or later / macOS 14 Sonoma 或更新版本
- Apple Silicon or Intel Mac / Apple 芯片或 Intel 芯片 Mac
- Universal 2 app (ARM64 + x86_64) / Universal 2 应用（ARM64 + x86_64）

### macOS (Universal 2) / macOS（Universal 2）

- [下载 Lokrel 1.4.2 DMG / Download Lokrel 1.4.2 DMG](https://github.com/Lokrel/lokrel/releases/download/v1.4.2/Lokrel-1.4.2-macOS-Universal.dmg)
- [SHA-256 校验文件 / SHA-256 checksum](https://github.com/Lokrel/lokrel/releases/download/v1.4.2/Lokrel-1.4.2-macOS-Universal.dmg.sha256)
- [GitHub 发布说明 / Release notes](https://github.com/Lokrel/lokrel/releases/tag/v1.4.2)

安装包已通过 Apple 公证。已安装的用户可以在 Lokrel 菜单中选择「检查更新…」。

The installer is notarized by Apple. If Lokrel is already installed, choose “Check for Updates” from the Lokrel menu.

### 百度网盘下载 / Baidu Netdisk Download

- [百度网盘下载 1.4.2 / Download 1.4.2 via Baidu Netdisk](https://pan.baidu.com/s/1QAn_XI5cfxbYqrlZ97xHDw?pwd=eq6l)，提取码 / extraction code `eq6l`。

## 1.4.2 更新 / What's New in 1.4.2

打开「模型信息」或「项目详情」时，Lokrel 可以从 3MF 中的设计 ID 查询 MakerWorld 中国站的模型主页。已入库的文件无需重新导入。过期的原始下载地址会显示提示，避免打开报错页。

Model Information and Project Details can now look up the original MakerWorld China page from the design ID in a 3MF. Existing library entries work without reimporting. Expired original download links are labeled in Lokrel.

1.4 系列还改进了增量索引和 OBJ 预览，并加入了 3MF 项目详情、访达拖入和文件夹右键新建子文件夹。

The 1.4 series also improved incremental indexing and OBJ previews, and added 3MF Project Details, drag-and-drop import from Finder, and subfolder creation from the folder context menu.

---

## 快速开始

1. 打开 `lokrel.app`。
2. 点击“选择文件夹…”并选择存放模型的顶层目录。
3. 等待扫描完成，即可使用网格或列表浏览。
4. 点击任意模型，在右侧查看预览、文件、标签和备注。

以后再次打开 lokrel 时，已保存的资料库会立即显示，并在后台重新检查文件变化。也可以随时点击工具栏中的刷新按钮。

## Quick Start

1. Open `lokrel.app`.
2. Click “Choose Folder…” and select the top-level folder that contains your models.
3. Wait for scanning to finish, then browse in Grid or List view.
4. Select a model to see its preview, files, tags, and notes in the Inspector.

The saved library appears immediately the next time lokrel opens, followed by a background rescan. Use the refresh button at any time to rescan manually.

---

## 主要功能

- **中英双语**：跟随系统或单独应用语言设置，支持简体中文和英文，重启应用后生效。
- **多资料库与自动刷新**：切换已保存的资料库，自动检查本地和网络共享目录的变化。
- **浏览与整理**：方向键浏览、空格预览、同来源分组、多种排序，以及按整个项目移动或复制文件。
- **模型项目**：同一目录中的同名 3MF、STL、STEP、OBJ、图片、PDF 和 README 会自动归组。
- **3MF 封面**：优先读取文件内置缩略图并缓存。
- **STL 预览**：纯 STL 模型会自动生成卡片缩略图；在 Inspector 中可拖动旋转、滚动缩放。
- **OBJ 预览**：OBJ 模型同样支持缩略图、材质读取和交互式 3D 查看。
- **丰富元数据**：显示文件属性、3MF 内置作者、许可、创建软件和厂商字段；显示名称、作者、来源链接、许可和描述可以在 lokrel 中修改。
- **自定义封面**：右键模型，可选择关联图片或本机 JPG/PNG。
- **目录浏览**：按原始目录结构浏览模型，按需包含子文件夹。右键文件夹可新建子文件夹。
- **拖放文件**：从访达拖入模型进行导入，或将 Lokrel 中的项目拖到侧栏文件夹，在确认后移动整个项目。
- **3MF 项目详情**：按空格预览后可打开「项目详情」，查看文件内嵌的图片、打印盘、打印配置、富文本描述和来源信息。
- **标签管理**：创建、重命名或删除标签；使用数字快捷键设置标签，并支持拖放批量归类。
- **筛选与批量操作**：按标签、导入时间、文件类型和收藏状态筛选；支持多选和批量删除。
- **搜索与整理**：按模型名、关联文件名或标签实时搜索；支持收藏、标签、备注和撤销操作。
- **自动更新**：在 App 内检查新版本并一键升级。
- **打开与定位**：使用默认软件打开模型，或在 Finder 中显示原文件。

## Main Features

- **Chinese and English:** Follow the system or per-app language preference; restart the app to apply changes.
- **Multiple libraries and automatic refresh:** Switch saved libraries and detect changes in local and network folders.
- **Browse and organize:** Navigate with arrow keys, preview with Space, group by source, sort, and move or copy complete projects.
- **Model projects:** Matching 3MF, STL, STEP, OBJ, image, PDF, and README files in the same folder are grouped automatically.
- **3MF covers:** Embedded thumbnails are extracted and cached.
- **STL previews:** STL-only models receive generated card thumbnails. Drag to rotate and scroll to zoom in the Inspector.
- **OBJ previews:** OBJ models also support thumbnails, material loading, and interactive 3D viewing.
- **Rich metadata:** View file properties plus embedded 3MF author, license, source application, and vendor fields. Display name, author, source link, license, and description are editable inside lokrel.
- **Custom covers:** Right-click a model to use a related image or choose a JPG/PNG from your Mac.
- **Folder browsing:** Browse the original directory structure and include nested folders as needed. Right-click a folder to create a subfolder.
- **Drag and drop:** Import models from Finder or drag a Lokrel project onto a sidebar folder and confirm the move.
- **3MF Project Details:** Press Space to preview, then open Project Details for embedded images, build plates, print profiles, rich descriptions, and source information when available.
- **Tag management:** Create, rename, or delete tags; use number shortcuts and drag-and-drop for batch tagging.
- **Filters and batch actions:** Filter by tags, import date, file type, or favorites; select and delete multiple models.
- **Search and organize:** Search model names, related filenames, or tags. Add favorites, tags, notes, and undo changes.
- **Automatic updates:** Check for new versions and install them directly in the app.
- **Open and reveal:** Open a model in its default app or reveal the original file in Finder.

---

## 自动归组规则

- 只关联位于**同一目录**且主文件名相同的文件。
- `Holder.3mf`、`Holder.stl`、`Holder.step` 和 `Holder.jpg` 会显示为一个 `Holder` 项目。
- 当一个目录中只有一个模型项目时，`README.md` 会自动归入该项目。
- 封面优先级为：自定义封面 → 同名关联图片 → 3MF 内置缩略图 → STL/OBJ 渲染图 → 默认图标。

## Automatic Grouping Rules

- Files are grouped only when they are in the **same folder** and share the same base name.
- `Holder.3mf`, `Holder.stl`, `Holder.step`, and `Holder.jpg` appear as one `Holder` project.
- `README.md` is attached automatically when its folder contains only one model project.
- Cover priority: custom cover → related image → embedded 3MF thumbnail → rendered STL/OBJ thumbnail → default icon.

---

## 文件与隐私

lokrel 不会修改模型原文件。标签、收藏、备注和封面选择保存在本机数据库中；缩略图保存在本机缓存中。没有登录、上传或云同步。

目录树支持浏览和筛选。右键项目可移动、复制或创建文件夹；文件操作会先列出源路径和目标路径供确认。同来源分组默认不移动文件。

## Files and Privacy

lokrel does not modify original model files. Tags, favorites, notes, and cover choices are stored in a local database, while thumbnails stay in the local cache. There is no account, upload, or cloud sync.

The folder tree supports browsing and filtering. Right-click projects to move, copy, or create a folder; file operations show source and destination paths for confirmation. Source grouping does not move files by default.

---

## 当前支持

模型文件：`3MF`、`STL`、`STEP/STP`、`OBJ`、`F3D`、`IGES/IGS`  
关联文件：`JPG/JPEG`、`PNG`、`WEBP`、`PDF`、`MD`、`TXT`

lokrel 是资源管理器，不负责切片、打印或编辑模型。

## Currently Supported

Model files: `3MF`, `STL`, `STEP/STP`, `OBJ`, `F3D`, `IGES/IGS`  
Related files: `JPG/JPEG`, `PNG`, `WEBP`, `PDF`, `MD`, `TXT`

lokrel is an asset manager. It does not slice, print, or edit models.

---

## Donate / 捐赠

Donation options are not configured yet.  
捐赠方式暂未配置。

---

## 发布打包

`Scripts/release.sh` 会生成 `dist/archive/` 下的 `.app` archive，使用 Developer ID 签名并开启 Hardened Runtime，然后生成、签名、notarize、staple DMG，并更新 Sparkle 使用的 `docs/appcast.xml`。Apple 凭据和 Sparkle 更新私钥都不会写入仓库。

每次发布必须同时递增 `CFBundleVersion`，并将更新后的 `docs/appcast.xml` 提交到网站，App 才能检测并安装新版本。

```bash
export LOKREL_DEVELOPER_ID_APPLICATION="Developer ID Application: Your Name (TEAMID)"
export LOKREL_NOTARY_APPLE_ID="you@example.com"
export LOKREL_NOTARY_TEAM_ID="TEAMID"
export LOKREL_NOTARY_PASSWORD="xxxx-xxxx-xxxx-xxxx"
Scripts/release.sh
```

也可以将公证凭据保存在钥匙串中，并设置 `LOKREL_NOTARY_KEYCHAIN_PROFILE` 使用该配置。

## Release Packaging

`Scripts/release.sh` creates an archived `.app` under `dist/archive/`, signs it with Developer ID and Hardened Runtime, then creates, signs, notarizes, and staples the DMG. It also updates `docs/appcast.xml` for Sparkle. Apple credentials and the Sparkle private update key stay outside the repository.

Every release must increment `CFBundleVersion` and publish the updated `docs/appcast.xml` so the app can discover and install the new version.

```bash
export LOKREL_DEVELOPER_ID_APPLICATION="Developer ID Application: Your Name (TEAMID)"
export LOKREL_NOTARY_APPLE_ID="you@example.com"
export LOKREL_NOTARY_TEAM_ID="TEAMID"
export LOKREL_NOTARY_PASSWORD="xxxx-xxxx-xxxx-xxxx"
Scripts/release.sh
```

Alternatively, store notarization credentials in Keychain and set `LOKREL_NOTARY_KEYCHAIN_PROFILE` to use that profile.

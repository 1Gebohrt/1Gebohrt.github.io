# Gebohrt 的小站

一个用 **Hugo + PaperMod** 搭起来的个人博客：手绘插画、玻璃拟态、柔和的粉紫配色，文章、教程、随笔、项目和友链都能直接写。

站点本身没有前端框架、没有构建工具链，只有 Hugo 一个可执行文件 + 手写的 CSS/JS。

---

## 特性

- **首页**：手绘黄昏山谷插画（SVG，可随鼠标轻微视差）、玻璃拟态文案卡、统计条、跑马灯
- **深浅色主题**：跟随系统，可手动切换，选择记在 localStorage
- **栏目**：文章 / 教程 / 随笔（内容型），项目 / 友链 / 关于（数据驱动）
- **文章页**：面包屑、目录（可折叠）、阅读进度条、上下篇、标签、代码高亮与一键复制
- **归档页**、**站内搜索**（Fuse.js 全文搜索）、自定义 **404**
- **响应式**：1080 / 900 / 720 / 520 四档断点，窄屏导航折成两行
- 无追踪脚本，无广告，无评论系统

---

## 快速开始

需要 **Hugo extended ≥ 0.158**（主题要求）。Windows 上：

```powershell
winget install --id Hugo.Hugo.Extended -e
```

装完关掉终端重开，然后在本目录：

```powershell
.\preview.ps1          # 本地预览，自动打开 http://localhost:1313/
.\preview.ps1 -Draft   # 连草稿一起看
.\preview.ps1 -Build   # 生成静态站点到 public/
```

也可以双击 `preview.cmd`。

不想用脚本就手动：

```powershell
hugo server --disableFastRender
hugo --minify            # 生产构建
```

---

## 目录结构

```
gebohrt-blog/
├─ hugo.toml                 # 站点配置：标题、菜单、语言、代码高亮…
├─ data/
│  ├─ profile.yaml           # 首页文案：banner / stats / cards / outro / ticker / projects
│  ├─ about.yaml             # 关于页：hero / quote / facts / now / skills / timeline / loves / guides
│  └─ friends.yaml           # 友链页：我 / 灵感来源 / 朋友们
├─ content/
│  ├─ posts/                 # 技术文章
│  ├─ notes/                 # 教程笔记
│  ├─ life/                  # 生活随笔
│  ├─ projects/_index.md     # 项目页（内容来自 profile.yaml 的 projects）
│  ├─ about/_index.md        # 关于页（内容来自 about.yaml）
│  ├─ friends/_index.md      # 友链页（内容来自 friends.yaml）
│  ├─ archives.md            # 归档页
│  └─ search.md              # 搜索页
├─ layouts/
│  ├─ index.html             # 首页
│  ├─ list.html              # 所有栏目列表（卡片网格 + 分页）
│  ├─ search.html            # 搜索页
│  ├─ 404.html
│  ├─ about/list.html        # 关于页
│  ├─ friends/list.html      # 友链页
│  ├─ projects/list.html     # 项目页
│  └─ _partials/
│     ├─ header.html         # 悬浮胶囊导航
│     ├─ hero-art.html       # 首页 SVG 插画（纯手写 path）
│     ├─ post-card.html      # 文章卡片
│     ├─ breadcrumbs.html
│     ├─ icon.html           # 图标集合（线性 + 品牌）
│     └─ extend_footer.html  # 注入 site.js
├─ assets/css/extended/      # 样式（Hugo 按文件名顺序合并，后写的覆盖先写的）
│  ├─ 00-base.css            # 变量、柔光背景、玻璃、导航、按钮、页脚
│  ├─ 10-home.css            # 首页
│  ├─ 20-post.css            # 列表卡片、文章页、归档
│  ├─ 30-about.css           # 关于页
│  ├─ 40-friends.css         # 友链 + 项目
│  ├─ 50-search.css          # 搜索页
│  └─ 90-mobile.css          # 响应式（放最后）
├─ static/
│  ├─ avatar.svg             # 站点头像 / logo
│  ├─ favicon.svg
│  └─ js/site.js             # 交互：导航收缩、入场动画、视差、复制、进度条
├─ i18n/zh-cn.yaml           # 界面文案翻译
├─ themes/PaperMod/          # 主题（已随仓库放在这里）
├─ preview.ps1 / preview.cmd # 一键预览/构建
└─ public/                   # 构建产物（已 gitignore）
```

---

## 写一篇文章

在对应栏目下新建 Markdown，比如 `content/posts/my-new-post.md`：

```markdown
---
title: "文章标题"
date: 2026-12-01
description: "一句话摘要，会出现在卡片和搜索结果里"
tags: ["Hugo", "建站"]
categories: ["技术"]
draft: false
---

正文从这里开始。支持标题、列表、引用、表格、代码块，也能用 `{{< >}}` shortcode。
```

- 文件名会成为 URL：`my-new-post.md` → `/posts/my-new-post/`
- `tags` 会出现在卡片封面上的 emoji 映射里（在 `layouts/_partials/post-card.html` 的 `$emojiMap` 中改）
- 想暂时不发布，写 `draft: true`，用 `.\preview.ps1 -Draft` 预览

**改栏目名称**：`hugo.toml` 里的 `[[menu.main]]`；栏目标题和描述在各自的 `_index.md`。

---

## 改文案（不用碰模板）

| 想改的东西 | 改这里 |
| --- | --- |
| 首页大标题、副标题、按钮、统计数字标签、跑马灯文字 | `data/profile.yaml` |
| 首页三张「我在做的事情」卡片 | `data/profile.yaml` → `cards` |
| 项目列表 | `data/profile.yaml` → `projects` |
| 关于页自我介绍、便签、设定、最近在做、技能、时间线、喜欢的事 | `data/about.yaml` |
| 友链：我的信息、灵感来源、朋友们 | `data/friends.yaml` |
| 站点标题、描述、关键词、菜单、页脚版权 | `hugo.toml` |
| 「分钟 / 字 / 目录 / 上一篇」等界面词 | `i18n/zh-cn.yaml` |

头像只在一处配置（`hugo.toml` 的 `[params] avatar`），换图两步：

1. 把图片放进 `static/`，比如 `static/avatar.jpg`（正方形最好，非正方形会自动居中裁切成圆形）；
2. 改 `hugo.toml` 第 50 行：`avatar = "/avatar.jpg"`。

导航栏、首页小名片、关于页大头像、404 页会一起更新。`static/avatar.svg` 是自带的猫，留着也行。
想把浏览器标签页的小图标也换掉，替换 `static/favicon.svg`（或改 `[params.assets]` 里的 `favicon` 指向新文件）。

---

## 改外观

所有颜色都集中在 `assets/css/extended/00-base.css` 开头的 `:root` 里：

```css
--bg: #fff8f2;        /* 页面底色 */
--ink: #2f2738;       /* 主文字 */
--peach / --rose / --lilac / --mint / --sky / --lemon;  /* 一组柔色 */
--grad-warm / --grad-cool / --grad-text;               /* 渐变 */
```

暗色是 `:root[data-theme="dark"]` 那一段。改完刷新页面即可，`hugo server` 会自动重编译。

首页插画在 `layouts/_partials/hero-art.html`，是一段手写 SVG（天空、太阳、山、松树、小房子、玻璃球），想换成自己的图就把这个 partial 换成 `<img>`。

---

## 部署

构建产物在 `public/`，任何静态托管都能用。以 **GitHub Pages** 为例：

1. 建仓库并推送本目录（`public/` 已在 `.gitignore`，不用提交）。
2. 仓库 **Settings → Pages → Source** 选 **GitHub Actions**，添加一个 Hugo 构建工作流（模板选 *Hugo* 即可）。
3. **重要**：把 `hugo.toml` 里的 `baseURL = "https://gebohrt.example.com/"` 改成你的真实地址（`https://用户名.github.io/仓库名/`）。地址不对会导致样式、图片和 RSS 全部 404。
4. 部署完成后访问该地址。

Vercel / Netlify 也类似：构建命令 `hugo --minify`，输出目录 `public`，环境变量里的 Hugo 版本选 `extended`。

---

## 一些小提示

- **主题更新**：`themes/PaperMod` 是随仓库带的完整主题副本（0.8 MB）。想升级就重新下载一份覆盖它，注意别覆盖 `layouts/` 和 `assets/css/extended/`（那些是本站在项目根目录覆盖主题的）。
- **搜索**：由 `hugo.toml` 的 `[outputs] home = ["HTML", "RSS", "JSON"]` + PaperMod 内置 Fuse.js 提供，构建时会生成 `index.json`。文章多了以后搜索会自动变慢一点点。
- **中文排版**：`hasCJKLanguage = true` 让字数统计按中文字符算，读文章时会显示「N 分钟 / N 字」。
- **构建报错 `undefined variable`**：Hugo 的 `{{ define }}` 里拿不到模板外层的变量，变量要在 `define` 内部重新取。
- **`.Site.Data` 已废弃**：Hugo 0.156 之后请用 `hugo.Data.profile` 这种写法。

---

Made with Hugo + PaperMod，样式与插画均为手写。

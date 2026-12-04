---
title: "Hugo 建站笔记：目录、模板与资源管线"
date: 2026-11-02
description: "从目录查找顺序、front matter 到 assets 与 static 的分工，整理一份可对照的 Hugo 使用说明。"
tags: ["Hugo", "建站"]
categories: ["技术"]
---

用 Hugo 建站，卡住人的通常不是模板语法，而是不知道它在什么时候、按什么顺序找文件。官方文档把这些规则分散在不同章节，下面按建站的实际顺序整理一遍：目录、front matter、模板、资源管线、部署。顺序本身也可以当作排查顺序。

## 一、目录结构：谁覆盖谁

规则可以概括成一句：项目目录优先于主题目录，具体路径优先于通用路径。一个最小可用的结构大致是这样：

```text
my-site/
├── hugo.toml
├── content/
│   ├── posts/
│   │   ├── _index.md
│   │   └── hello.md
│   └── notes/
├── layouts/
│   ├── posts/
│   │   └── single.html
│   └── _partials/
│       └── post-card.html
├── assets/
│   └── css/
│       └── main.css
├── static/
│   └── images/
└── themes/
    └── PaperMod/
```

渲染 `content/posts/hello.md` 时，模板的查找顺序是 `layouts/posts/single.html` → `layouts/_default/single.html` → 主题里的同名文件；列表页则是 `layouts/posts/list.html` → `layouts/_default/list.html`。都找不到时构建不会失败，只在终端留一行 `WARN found no layout file for "html" for kind "page"`，然后给出一个空白页。这行警告很容易被几十行输出淹没。

front matter 里的 `type` 会改变查找路径：写 `type: notes`，Hugo 就先找 `layouts/notes/single.html`。另外要分清 `_index.md` 与 `index.md`：前者定义列表页，本身不渲染成文章；后者是叶子资源包，会作为普通页面渲染，同目录下的图片等资源可以用相对路径引用。

## 二、front matter：最小集与常用字段

Hugo 支持 YAML、TOML、JSON 三种 front matter，项目里保持一致即可。最小集只有标题和日期，够用的集子大概是这样：

```yaml
---
title: "文章标题"
date: 2026-11-02
description: "一句话摘要，会出现在列表、搜索和分享卡片里。"
tags: ["Hugo", "建站"]
categories: ["技术"]
draft: false
---
```

`date` 建议写成 `2026-11-02` 或完整的 RFC 3339 带时区形式，两者在排序和 RSS 输出上行为不同。`draft: true` 的文章默认不参与构建，本地预览要加 `-D`。`slug` 决定 URL 末段，改了它等于换链接；`aliases` 可以为旧链接保留跳转；`weight` 只影响同级页面的排序，不影响日期归档。

摘要不一定要手写。配置里开启 `summaryLength` 后，Hugo 会截取正文前若干词作为摘要；但自动摘要经常在句子中间断开，正经文章还是手写 `description` 更稳。

## 三、模板与 partial：把重复的部分拆出去

Hugo 的模板继承靠 `baseof.html` 与 `define`。子模板只填自己那一段，其余交给基模板：

```go-html-template
{{ define "main" }}
  <article>
    <h1>{{ .Title }}</h1>
    <time datetime="{{ .Date.Format "2006-01-02" }}">{{ .Date.Format "2006-01-02" }}</time>
    {{ .Content }}
  </article>
  {{ partial "post-card.html" . }}
{{ end }}
```

`partial` 的第二个参数是上下文，`.` 表示把当前页传进去；不需要上下文时传 `dict` 更清楚。同一个 partial 在一个页面里被调用多次、且结果只依赖站点级数据时，用 `partialCached` 并给一个缓存键，可以省掉重复渲染：

```go-html-template
{{ partialCached "footer.html" . .Section }}
```

模板里常用的几个值：`.Site.Params` 取站点配置，`.Params` 取当前页 front matter，`.ReadingTime` 估算阅读时长，`.RelPermalink` 生成带子路径前缀的链接。自定义函数放在 `layouts/_partials/` 下，用 `return` 返回字符串，调用方式和普通 partial 一样。

## 四、assets 与 static：两条不同的管线

这是最容易放错的地方。两个目录里的文件都会被发布，但处理方式完全不同。

`static/` 是原样复制。放进去什么，站点根目录就出现什么，路径不变、不加指纹。适合 favicon、`robots.txt`、需要固定 URL 的验证文件，以及不想经过处理的字体。

`assets/` 参与资源管线。文件不会自动发布，必须用 `resources.Get` 取到，再决定是否压缩、合并、加指纹：

```go-html-template
{{ $css := resources.Get "css/main.css" | minify | fingerprint }}
<link rel="stylesheet" href="{{ $css.RelPermalink }}" integrity="{{ $css.Data.Integrity }}">
```

加指纹后文件名带内容哈希，可以放心设置长期缓存；内容一变，URL 就变。这也是 PaperMod 处理 `assets/css/extended/*.css` 的方式：目录下的文件会被自动匹配、拼接、压缩，项目里建同名目录即可覆盖主题样式，不需要改主题文件，升级时也不会被冲掉。

## 五、部署：三行检查

本地开发常用这组参数：

```bash
hugo server -D --port 1313 --bind 127.0.0.1 --disableFastRender
```

`-D` 连草稿一起渲染，`--disableFastRender` 牺牲一点速度，换取「改了一定重新构建」，调模板和 CSS 时很值。发布时跑一次不带 server 的构建：

```bash
hugo --gc --minify --cleanDestinationDir
```

`--gc` 清理无用的缓存资源，`--cleanDestinationDir` 删除 `public/` 里本次没有生成的文件。少了最后这个参数，旧页面会一直留在输出目录里，看起来像「构建成功但内容是旧的」。

发布前值得确认三件事：`hugo list drafts` 里没有本该发布的文章；`public/index.html` 里的链接带正确的子路径前缀；构建退出码是 0。站点部署在子路径时，`baseURL` 末尾的斜杠不能省，Markdown 里的根相对路径也要改用 `relURL` 生成。

Hugo 的学习曲线大致如此：语法半天能会，真正花时间的是记住它找文件的顺序和 URL 拼接的规则。把这两件事弄清楚，剩下的都是 CSS。

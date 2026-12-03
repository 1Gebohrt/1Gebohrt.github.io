---
title: "用 Hugo 搭静态博客：那些文档里没写的细节"
date: 2026-11-02
description: "从目录结构、模板查找顺序到自定义 CSS 的合并机制，把我实际踩过的坑按顺序记一遍。"
tags: ["Hugo", "建站"]
categories: ["技术"]
---

这个站用 Hugo 加 PaperMod，部署在 example.com 的 /blog/ 子路径下。上线前两周，我遇到的大部分问题不是「不会写模板」，而是不知道 Hugo 在什么时候、按什么顺序找文件。官方文档把这些规则拆在不同章节，下面按我实际踩坑的顺序记一遍，顺序本身也是排查时的顺序。

## 一、先看目录：谁会覆盖谁

Hugo 的规则一句话概括：项目目录优先于主题目录，越具体的路径优先于越通用的路径。先把最小可用的结构摆出来：

```text
gebohrt-blog/
├── hugo.toml
├── content/
│   ├── posts/
│   │   ├── _index.md
│   │   └── why-i-write.md
│   └── notes/
├── layouts/
│   ├── _default/
│   │   └── single.html
│   └── partials/
│       └── custom-footer.html
├── assets/
│   └── css/
│       └── extended/
│           ├── 01-vars.css
│           └── 02-post.css
├── static/
│   └── images/
└── themes/
    └── PaperMod/
```

渲染 `content/posts/why-i-write.md` 时，Hugo 按这个顺序找模板：`layouts/posts/single.html` → `layouts/_default/single.html` → 主题里的同名文件。列表页则是 `layouts/posts/list.html` → `layouts/_default/list.html`。如果都没有，构建不会失败，只会在终端留一行 `WARN found no layout file for "html" for kind "page"`，然后给你一个空白页——这行警告很容易被淹没在几十行输出里。

`type` 字段会改变查找路径：front matter 里写 `type: notes`，Hugo 就会先找 `layouts/notes/single.html`。`_index.md` 则对应列表页，不是普通文章；我一开始把栏目介绍写成 `index.md`，结果它被当成一篇正文渲染，列表页还是空的。

## 二、baseURL：多一个斜杠，少一堆 404

如果站点部署在域名根目录，`baseURL = "https://gebohrt.example.com/"` 就行；如果像我一样放在子路径，末尾的斜杠必须保留：

```toml
baseURL = "https://gebohrt.example.com/blog/"
relativeURLs = false
canonifyURLs = false
```

少了这个斜杠，Hugo 拼接出来的永久链接可能变成 `https://gebohrt.example.com/blogposts/...`，CSS 和图片也会指到错误的位置。更常见的坑是 Markdown 里的根相对路径：`![封面](/images/cover.png)` 在本地 `hugo server` 下正常，因为本地就是从根目录跑的；部署到 `/blog/` 后，浏览器会去请求 `https://gebohrt.example.com/images/cover.png`，控制台一片 `404`，页面还能打开，只是没有样式。

在模板里不要手写 `/images/...`，用 `relURL` 或 `absURL`：

```go-html-template
<img src="{{ "images/avatar.png" | relURL }}" alt="头像">
<a href="{{ "/posts/" | relURL }}">文章</a>
```

`relURL` 会带上 `/blog/` 前缀，`absURL` 会再补上域名。另一个容易忽略的是 `hugo server` 的 baseURL：它默认读配置，本地预览子路径站点时，加 `--baseURL http://127.0.0.1:1313/blog/` 才能和线上一致。

## 三、assets/css/extended：不用改主题的样式入口

PaperMod 的 `head.html` 里有一段逻辑：把 `assets/css/extended/*.css` 全部匹配出来，拼成一个 `extended.css`，压缩后再和主题的核心样式合并、加指纹。也就是说，我只要在项目里建这个目录，放进去的 CSS 就会自动生效，不需要改主题，也不需要往 `hugo.toml` 里加配置。

我实际的做法是按用途拆文件，用数字前缀控制顺序：

```css
/* assets/css/extended/01-vars.css */
:root {
  --content-gap: 24px;
}

/* assets/css/extended/02-post.css */
.post-content h2 {
  margin-top: 2.2em;
}
```

这里有两个细节。第一，主题自己也有 `assets/css/extended/blank.css`，项目里的文件会和它一起参与拼接；不要因为看到主题里有同名目录就以为要改主题。第二，样式改了但页面没变，先确认不是浏览器缓存：Hugo 会给合并后的文件加指纹，正常情况下 URL 会变；如果开了 `--disableFastRender` 仍然没变化，再检查文件是不是放在了 `static/css/` 而不是 `assets/css/`——前者不会参与这套管道。

顺带一提，`resources.Match` 的匹配范围包含主题和项目两边的资源，项目文件会覆盖主题同名文件。这也是自定义样式的推荐入口：升级主题时，`assets/css/extended/` 不会被覆盖。

## 四、hugo server 与构建时的几个报错

本地开发我常用这组参数：

```bash
hugo server -D --port 1313 --bind 127.0.0.1 --disableFastRender
hugo --gc --minify
```

`-D` 会连草稿一起渲染，`--disableFastRender` 牺牲一点速度换取「改了就一定重新构建」，在调模板和 CSS 时很值。发布前跑一次不带 server 的 `hugo --gc --minify`，它会清掉没用的缓存资源并压缩输出，很多在开发服务器上看不出来的问题会在这时暴露。

两个我遇到过多次的报错：

- `Error: module "PaperMod" not found; either add it as a Hugo Module or store it in ".../themes"`：主题目录是空的，通常是克隆仓库时没带子模块。执行 `git submodule update --init --recursive` 就好。
- `bind: Only one usage of each socket address (protocol/network address/port) is normally permitted`：1313 端口被上一次没退干净的 `hugo server` 占着。Windows 下用 `netstat -ano | findstr :1313` 找到 PID，再决定是结束进程还是换端口。

还有一次构建成功但页面是旧的，原因是 `public/` 目录里残留了上一次部署的文件，而这次的 `--cleanDestinationDir` 没开。现在的习惯是部署脚本里固定写 `hugo --gc --minify --cleanDestinationDir`，不给自己留「看起来构建了」的错觉。

## 五、部署前的三行检查

我现在每次发布前只看三件事：`hugo list drafts` 里没有本该发布的文章、`public/index.html` 里的链接带 `/blog/` 前缀、`hugo --minify` 的退出码是 0。前两条各花十秒，能挡掉大部分「本地好好的，线上白屏」。

Hugo 的学习曲线大概就是这样：语法半天就能会，真正花时间的是记住它找文件的顺序和 URL 拼接的规则。把这两件事弄清楚，剩下的都是 CSS。

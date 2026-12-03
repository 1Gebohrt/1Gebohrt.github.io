---
title: "调试的第一原则：先假设自己是错的"
date: 2026-10-21
description: "大部分「玄学 Bug」其实是自己漏掉的一个前提，这篇写我核对前提的清单。"
tags: ["调试", "工程习惯"]
categories: ["技术"]
---

上周二凌晨两点，一个每天跑的备份脚本失败了，白天手动执行却正常。我查了四个小时，最后发现是 crontab 的 `PATH` 里没有 `/usr/local/bin`，脚本调用的 `rclone` 根本没被找到。这件事之后，我把排查流程整理成五条，每次先假设「我漏了一个前提」，而不是假设「系统有鬼」。

## 一、先确认改动真的生效

最常见的情况是：代码改了，跑的还是旧进程。`systemctl restart` 忘了执行、Flask 的 debug reloader 没开、Docker 镜像没重建、甚至编辑的是另一份 checkout。判断方法很土但有效：在改动处加一行会打印时间戳的日志，或者直接查文件路径：

```bash
python -c "import app; print(app.__file__)"
systemctl show backup.service -p ExecStart
```

我有一次在 `~/project` 里改了半天，服务实际跑的是 `/opt/project`，两个目录只差一个软链接。还有一次是浏览器缓存：接口返回 200，但响应头里的 `ETag` 没变，前端拿的是旧 JSON。改配置也一样：Nginx 改完 `nginx -t` 通过，只说明语法没错，不代表进程已经加载；`nginx -s reload` 和 `systemctl restart nginx` 在容器里可能是两回事。先确认「我改的东西被加载了」，能省掉后面一半的功夫。

## 二、确认输入是真实的输入

第二个前提是数据。看起来一样的 CSV，可能第一列带着 BOM；看起来是空行，可能只有一个 `\r`；看起来是数字，可能是字符串 `"3 "`。我遇到过一个 `KeyError: 'id'`，查了半小时才发现表头是 `\ufeffid`——Excel 导出 UTF-8 CSV 时加的字节顺序标记。

现在的习惯是先把输入打印成可验证的形式：

```python
with open(path, "rb") as f:
    print(repr(f.readline()[:80]))
```

`repr` 会把 `\ufeff`、`\r\n`、尾随空格都显示出来。对二进制或编码问题，再用 `file -i` 和 `xxd | head` 看一眼。不要相信编辑器里看到的样子，要相信字节。

## 三、把错误信息读完

错误信息通常已经把答案写出来了，只是被截断或被忽略。Python 的异常链要看到最底下那个原始异常（`The above exception was the direct cause of...` 之后的那段），而不是只看最后一行；Shell 脚本里 `cmd | grep ...` 会把退出码换成 `grep` 的，前面命令失败也看不出来，加 `set -o pipefail` 才会暴露。日志被 `2>/dev/null` 吞掉、被 `|| true` 兜底、被日志级别过滤，都是常事。

一个具体的例子：`PermissionError: [Errno 13] Permission denied: '/var/lib/backup'` 看起来是权限问题，实际可能是父目录少了执行位，或者服务以 `User=backup` 运行，而目录的属主还是 root。先把完整堆栈和退出码留下来，再谈猜测。

## 四、确认环境与版本一致

本地 Python 3.12、服务器 3.11，本地能跑 `type Point = tuple[int, int]`，服务器直接 `SyntaxError`；本地有 `tzdata`、容器里没有，`ZoneInfo("Asia/Shanghai")` 直接抛 `ZoneInfoNotFoundError`。这类问题最像「玄学」，因为代码一模一样。

我现在的检查顺序是：语言版本（`python -VV`、`node -v`）、依赖锁文件（`pip freeze` 或 `uv lock`）、系统时区与 locale（`timedatectl`、`locale`）、文件系统大小写（Windows 不区分，Linux 区分）。容器里再确认镜像标签是不是 `latest`——`latest` 等于没有版本。

## 五、把问题缩到能一次复现

如果前面四条都过了，就开始删。删掉无关的配置、无关的输入、无关的依赖，直到剩下一个能在 30 秒内跑完的最小例子。删的过程中经常会发现：「删掉这段就好了」——那说明问题就在这段，而不是在别处。

有些问题不能稳定复现，比如每 16 次请求失败一次。这种时候不要猜，先加可观测性：请求 ID、连接池大小、耗时直方图。我遇到过一次 `QueuePool limit of size 5 overflow 10 reached`，原因是某个分支忘了 `close()`，连接泄漏到第 16 次请求才爆。没有指标，只靠读代码，再读一天也找不到。

如果问题是最近才出现的，`git bisect` 比人眼快得多：先标一个已知正常的提交和一个已知出错的提交，它会在对数步内把范围缩到某一次改动。定位到可疑提交后别急着改，先用临时分支把现场保留下来——我吃过亏，一边排查一边顺手重构，最后 Bug 没了，也不知道是哪一行修好的。

这五条不保证一次修好，但能保证每次排查都在缩小范围，而不是在随机尝试。所谓「先假设自己是错的」，不是自我否定，而是承认：我对系统的了解一定少于系统本身的复杂度。先把前提一个个核对掉，剩下的才配叫 Bug。

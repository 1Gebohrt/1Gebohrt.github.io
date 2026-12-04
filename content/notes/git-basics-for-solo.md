---
title: "单人开发的 Git 工作流"
date: 2026-10-30
description: "没有代码评审，也值得一套能回退、能追溯的提交习惯：粒度、分支、忽略规则、回滚与远端同步。"
tags: ["Git", "工具"]
categories: ["教程"]
---

一个人写代码，没有 PR，没有 code review，也没有「谁把主分支搞挂了」的追责会。只用 `add`、`commit`、`push` 也能跑起来，但真出问题时，能把人从坑里捞出来的往往是另外几个命令。下面这套流程针对单人项目，目标是三件事：改动可追溯、错误可回退、历史能看懂。

## 一、提交粒度：一次只做一件事

判断标准很简单：这个 commit 能不能被单独 revert，而不牵连别的改动。提交信息里出现「顺便」「以及」「还有」，大概率应该拆开。

最常见的坏 diff 是格式化与逻辑混在一起。编辑器保存时格式化了 200 行，真正修 Bug 的只有 3 行，结果 diff 里全是空白变化，过一段时间再回看，根本找不出重点。用 `git add -p` 逐块暂存，把格式化留到另一个 commit：

```bash
git add -p
git diff --cached --stat
git commit -m "fix(parser): 空行被当作记录分隔符" -m "索引因此多走一步，读到文件尾时越界。补一个空行用例。"
```

`-p` 会逐块询问 `y/n/s`，`s` 可以把一个块再拆小。提交信息第一行写「做了什么」，空一行，正文写「为什么」；不要写「update」「fix bug」这种等于没写的话。过一阵子用 `git log --oneline` 翻过去，能一眼看出哪次改动值得回看，靠的就是这些具体的动词。

如果提交后才发现混进了调试输出，处理方式取决于有没有推送：没推送就用 `git commit --amend` 改掉；已经推送就别硬改历史，另开一个 `chore: 移除调试输出` 的提交更诚实。历史不需要漂亮，需要能看懂。

## 二、分支策略：主分支始终能跑

一个人也需要分支，理由不是协作，而是隔离风险。`main` 应该随时处于可运行状态；任何「可能要做几天、也可能做不出来」的想法，都放到单独的分支上：

```bash
git switch -c try/new-toc
git switch main
git branch --merged main
git branch -d try/old-idea
```

分支名用 `try/`、`exp/` 开头，提醒自己它是草稿；`feature/` 用于确定要做的功能，`fix/` 用于明确的修复。做成了就 squash 合并回 `main`，做不成就删掉，主分支的历史里不会留下半成品。`git branch -d` 在分支未合并时会拒绝删除，这是保护；确认不要了再用 `-D`。

短期分支还有一个好处：它让「放弃」变得便宜。改动一直在主分支上，人容易舍不得删，最后带着一堆死代码继续往前走；放在分支上，删掉只需要一秒。

## 三、`.gitignore`：先写规则，再提交

忽略规则应该从项目第一天就存在，而不是等到 `node_modules` 被提交之后才补：

```gitignore
node_modules/
dist/
.env
*.log
.DS_Store
Thumbs.db
```

规则从仓库根目录生效。`/dist` 只忽略根目录下的 `dist`，`dist/` 会忽略任意层级；`*.log` 不区分目录。已经被跟踪的文件再加进 `.gitignore` 不会生效，要先 `git rm --cached <file>`，让它脱离索引但保留在磁盘上。

密钥、令牌、本地数据库不要只靠 ignore 兜底。提交前用 `git diff --cached` 看一眼实际内容，比事后清理历史省事得多；一旦密钥进了提交并推到远端，就只能当作已经泄露处理。

## 四、回滚：reset、revert 与 reflog

三种场景对应三组命令，混用容易出事。

改动还没提交，想丢掉工作区的修改：

```bash
git restore <file>
git restore --staged <file>
```

已经提交但没推送，想改写最近一次提交或退回上一个状态：

```bash
git reset --soft HEAD~1    # 保留改动，回到暂存区
git reset --mixed HEAD~1   # 保留改动，回到工作区
git reset --hard HEAD~1    # 丢弃改动，慎用
```

已经推送，就不要改写历史，用 `revert` 生成一个反向提交：

```bash
git revert <hash>
```

误删分支、`reset --hard` 到错误位置，靠 `reflog` 捞回来。它记录 HEAD 的每一次移动：

```bash
git reflog --date=iso
git branch rescue HEAD@{4}
```

先把目标提交挂到一个新分支上，确认内容没错，再决定怎么合并；直接 `reset --hard` 是第二步，不是第一步。`reflog` 默认保留 90 天，但不可达的提交对象默认 30 天后可能被清理，而且它只存在本机。没推送过的提交，对象被 gc 清掉就真的没了。

## 五、远端同步：备份，也是时间线

单人项目同样需要远端，它首先是备份，其次才是多设备同步。第一次推送时建立跟踪关系：

```bash
git remote -v
git push -u origin main
```

日常同步的顺序是「先取、再看、后合」：

```bash
git fetch --prune
git log --oneline HEAD..origin/main
git pull --rebase
```

`fetch` 只更新远端引用，不动工作区，可以先看清差异再决定；`--prune` 会清掉远端已删除的分支引用。`pull --rebase` 把本地提交接到远端之后，历史是一条直线；出现冲突时解决后 `git rebase --continue`，想放弃就 `git rebase --abort`。标签不会随 `push` 自动上传，发版本时要单独 `git push --tags`。

## 一张对照表

| 场景 | 先做什么 | 再做什么 |
| --- | --- | --- |
| 改乱了，想回到上次提交 | `git diff` 看范围 | `git restore <file>` 或 `git reset --hard` |
| 刚 commit 发现漏了文件 | `git add <file>` | `git commit --amend --no-edit` |
| 误删分支 | `git reflog` 找 hash | `git branch <name> <hash>` |
| 想暂存但不想 commit | `git stash push -u -m "..."` | `git stash pop` |

表格里的命令都不复杂，难的是在慌的时候还记得先看一眼再动手。一个人写代码，没人替你兜底，Git 就是那个兜底。

---
title: "一个人写代码，Git 也值得认真用"
date: 2026-10-30
description: "没有协作需求时，Git 依然是最好的「后悔药」和「思路记录器」。"
tags: ["Git", "工具"]
categories: ["教程"]
---

我一个人写代码，没有 PR，没有 code review，也没有「谁把主分支搞挂了」的追责会。按理说 Git 可以只用到 `add`、`commit`、`push` 三个命令，但我还是认真用它，原因很实际：它是唯一能让我在三天后知道自己当时在想什么、并且在改错时真的退回去的工具。

## commit 粒度：一次只做一件事

判断标准很简单：这个 commit 能不能被单独 revert，而不牵连别的改动。如果你在写提交信息时用了「顺便」「以及」「还有」，大概率应该拆开。

我常犯的错是把格式化改动和逻辑改动混在一起。编辑器保存时自动格式化了 200 行，真正修 Bug 的只有 3 行，结果 diff 里全是空白变化，review（哪怕是未来的自己）根本看不出重点。现在我会先 `git add -p` 逐块暂存：

```bash
git add -p
git diff --cached --stat
git commit -m "fix(parser): 空行被当作记录分隔符" -m "索引因此多走一步，读到文件尾时越界。补一个空行用例。"
```

`-p` 会让你逐块选择 `y/n/s`，把格式化单独留到另一个 commit。提交信息第一行写「做了什么」，空一行，正文写「为什么」；不要写「update」「fix bug」这种等于没写的话。半年后 `git log --oneline` 翻过去，能一眼看出哪一次改动值得回看，靠的就是这些具体的动词。

如果提交后才发现混进了调试输出，处理方式取决于有没有 push：没 push 就用 `git commit --amend` 改掉；已经 push 就别硬改历史，另开一个 `chore: 移除调试输出` 的提交更诚实。历史不需要漂亮，需要能看懂。

## 分支是草稿纸

一个人也需要分支，因为主分支应该始终能跑。任何「可能要做三天、也可能做不出来」的想法，我都开一个分支：

```bash
git switch -c try/new-toc
# 改到一半，先确认主分支干净
git switch main
git branch --merged main
git branch -d try/old-idea
```

分支名用 `try/`、`exp/` 开头，提醒自己它是草稿。做成了就 squash 合并回 main，做不成就删掉，主分支的历史里不会留下半成品。`git branch -d` 在分支未合并时会拒绝删除，这是保护；确认不要了再用 `-D`。

我最长的一个实验分支活了 11 天，改了 600 行，最后发现方向不对，删掉时只花了一秒。要是这些改动一直在主分支上，我可能舍不得删，然后带着一堆死代码继续往前走。

## stash：临时收起，不是长期仓库

写到一半被叫去修线上问题，是最典型的 stash 场景。我习惯带名字和路径，避免一周后面对 `stash@{3}` 完全不记得里面是什么：

```bash
git stash push -u -m "wip: 目录层级样式" -- content/ layouts/
git stash list
git stash pop
```

`-u` 会连未跟踪文件一起收，`--` 后面限定路径，避免把不想收的改动带走。`pop` 会在应用后删除记录，`apply` 则保留；如果冲突了，解决完再 `git stash drop`。

但 stash 不是备份：它只存在本地 `.git` 里，换电脑、删仓库、手滑 `git stash clear` 都会没。超过一天没处理的 stash，我会转到分支上，哪怕只是个 `wip/` 分支。

## reflog：最后的保险

`git reflog` 记录 HEAD 的每一次移动，包括 reset、rebase、checkout。误删分支、`reset --hard` 到错误位置，都能从这里捞回来：

```bash
git reflog --date=iso
git branch rescue HEAD@{4}
git reset --hard HEAD@{2}
```

先 `git branch rescue <hash>` 把目标提交挂到一个新分支上，确认内容没错，再决定怎么合并。直接 `reset --hard` 是第二步，不是第一步。

reflog 默认保留 90 天，但不可达的提交对象默认 30 天后就会被清理；而且 reflog 只存在本机。没 push 过的提交，如果对象被 gc 清掉，就真的没了。所以「本地 commit 等于安全」是错觉，重要节点还是要推到远端，哪怕是私有仓库。

## 一张对照表

| 场景 | 先做什么 | 再做什么 |
| --- | --- | --- |
| 改乱了，想回到上次提交 | `git diff` 看范围 | `git restore <file>` 或 `git reset --hard` |
| 刚 commit 发现漏了文件 | `git add <file>` | `git commit --amend --no-edit` |
| 误删分支 | `git reflog` 找 hash | `git branch <name> <hash>` |
| 想暂存但不想 commit | `git stash push -u -m "..."` | `git stash pop` |

表格里的命令都不复杂，难的是在慌的时候还记得先看一眼再动手。一个人写代码，没人替你兜底，Git 就是那个兜底。

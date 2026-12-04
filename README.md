# Kindle 离线农历台历

把 Kindle 放在桌上，用一页中文月历查看公历、农历、休假与调休。打开 KUAL 中的「桌面台历」即可进入，退出 KOReader 即可回到 Kindle 书库。

![台历月视图（按 600 × 800 绘制的示意图）](docs/preview.png)

## 先在电脑上试试

下载并解压项目，双击 `index.html`。可以左右翻月、点「今」回到本月，或点「全部语录与知识」浏览、搜索完整内容库。电脑预览在电量处显示占位符，Kindle 上读取实际电量。

## 安装到 Kindle

v0.1.0 的适配目标是 **Kindle 入门版第八代（KT3）、固件 5.14.1、竖屏 600 × 800**。需要已经能运行 KUAL。其他机型和固件尚待验证。

1. 退出 KOReader，用 USB 数据线连接 Kindle，等它出现在电脑上。
2. 在 Mac 上双击解压目录中的 `安装到Kindle.command`。已有 KOReader 时直接复用。仅有 KUAL 时，脚本会通过 Mac 下载官方 `kindlepw2` 安装包并校验 SHA-256。
3. 安全弹出 Kindle，再打开 **KUAL → 桌面台历**。台历运行时可全程使用飞行模式。

手动安装及移除步骤见[使用说明](使用说明.txt)。安装包仅含本项目的插件、启动入口和离线资料。KOReader 可从[上游 Releases](https://github.com/koreader/koreader/releases)获取。

## 桌面使用

- 周日为首列，休息日为浅灰，放假标「休」，补班标「班」。倒计时从北京时间当天算到下一段已收录假期的第一天。
- 收录 1901–2100 年农历和 2007–2027 年休班安排，后续年份的放假安排需要更新数据。
- 公开版有 **107 句古典语录、24 条知识**。每天首次进入、跨日和「换一句」都从本轮尚未展示的内容中随机抽取。
- 清醒时每刻钟更新底部时间和电量。KOReader 接管锁屏时保留台历，并在电量旁显示小锁。深度休眠期间暂停计时，唤醒后补刷日期。整机重启后需从 KUAL 打开。

## 添加自己的语录

在 Kindle USB 磁盘根目录新建 UTF-8 文本文件 `calendar-quotes.tsv`，每行按「作者、出处、正文」排列，中间用制表符分隔。正文上限为 40 个字符，适合两行显示。退出 KOReader 并重新打开后，新内容会加入设备的随机库。电脑预览展示内置公开库。

## 数据和许可

项目原创代码采用 **AGPL-3.0-only**。[完整许可证](LICENSE)

农历使用 [lunar-javascript](https://github.com/6tail/lunar-javascript) 1.7.8，放假安排来自 [holiday-cn](https://github.com/NateScarlet/holiday-cn)。两份上游 MIT 声明保存在[插件目录](koreader/plugins/kt3calendar.koplugin/)，也内嵌在 HTML 预览中。古典原文保留作者和作品出处。知识条目使用中文转述，原始资料链接可在 HTML 内容库中查看。

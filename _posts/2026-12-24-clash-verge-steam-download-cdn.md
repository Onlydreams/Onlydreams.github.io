---
layout: post
title: "Clash Verge 下 Steam 下载慢：游戏下载已经直连，为什么还在用海外 CDN？"
date: 2026-12-24 17:05:00 +0800
categories: [网络与代理]
tags: [clash-verge, mihomo, steam, cdn, tun]
series: [network-proxy]
series_order:
  network-proxy: 5
status:
  label: 当前可用
  verified: 2026-12-24
  environment: Windows / Clash Verge Rev 2.6.0 / Mihomo 1.19.35 / TUN
  risk: 已复测当前订阅的登录、游戏下载及商店和社区入口。CDN 分配会随网络与服务状态变化。
---

Steam 选了中国大陆下载区，Clash Verge 的连接页也显示游戏下载走 `DIRECT`，实际下载仍可能落到境外 CDN。这次排查发现，Steam 的数据连接已经直连，负责登录的 `steamserver.net` 连接却还走代理。把这条连接改为直连并重新登录后，Steam 的 `IPCountry` 从 `JP` 变为 `CN`，三个中国大陆 CDN 开始传输游戏数据，商店和社区也通过原有代理策略正常访问。

---

## 下载已经直连，为什么还值得查登录连接

我用的是 500 Mbps 宽带。Steam 下载偏慢时，我在 Clash Verge 里连续采样约一分钟，游戏下载平均约 76 Mbps，六条 CDN 连接都走 `DIRECT`。同一时段磁盘忙碌度较低，Steam 的下载限速已关闭，网卡的总接收量也和 Steam 的下载量接近。

我重新选择原来的中国大陆下载区并重启了 Steam。把重启后的 `content_log.txt` 和同机此前跑到 568 Mbps 的记录一比，两次请求的是同一个下载区。此前从中国大陆 CDN 下载，这次主要连到香港和东京。我又查了 Clash Verge 的连接页，发现 Steam 通过代理连接了 `steamserver.net` 下的连接管理服务器。打开 Steam 控制台查询，`IPCountry` 显示为 `JP`。

下载区会作为区域标识传给 Steam 的内容服务器目录。目录返回一组可用的 Valve 缓存服务器和第三方 CDN，客户端可以同时从多个来源拉取数据。这组候选可以跨地区，所以即使选定了一个下载区，实际传输数据的域名仍需要从连接表或下载日志核对。[Steam 下载排查](https://help.steampowered.com/en/faqs/view/5AC5-8056-E88F-F3FF) · [Steam 内容分发研究](https://www.iijlab.net/en/members/romain/pdf/chris_pam2024.pdf#page=5)

## 先确认是数据绕路，还是登录出口影响选服

打开 Clash Verge 的**连接**页，在 Steam 下载期间筛选 `steamcontent.com`，重点看有持续下载流量的连接和它命中的规则。Mihomo 从上往下匹配规则。我最初的配置里已有 `steamcontent.com` 的直连规则，但 `google2.cdn.steampipe.steamcontent.com` 会先命中更靠前的 `DOMAIN-KEYWORD,google,Proxy`。把下载域名的直连规则放在前面，才解决了这个域名的出口问题。[Mihomo 路由规则](https://wiki.metacubex.one/config/rules/)

如果下载连接已经显示 `DIRECT`，但仍反复分配到境外 CDN，再打开 `steam://open/console`，在 Steam 控制台输入 `user_info`，查看 `IPCountry`。同时在 Clash Verge 的连接页查 `steamserver.net`，确认 Steam 当前登录连接使用的出口。`IPCountry` 是 Steam 对当前登录 IP 的地区识别，和**设置 → 下载 → 下载地区**是两个可以分别核对的字段。[Dogfight360 的 Steam 下载区排查](https://www.dogfight360.com/blog/knowledge-base/fix_steamdl_region/)

## 让 Steam 控制连接直连

在 Clash Verge Rev 的**订阅**页，右键当前订阅，打开**编辑规则**，将下面这条加入前置规则。它要排在会命中该域名的代理规则和末尾的 `MATCH` 之前。使用订阅的本地规则扩展，刷新远程订阅时也能保留这条配置。[Clash Verge Rev 订阅规则说明](https://github.com/clash-verge-rev/clash-verge-rev/discussions/4060)

```yaml
- DOMAIN-SUFFIX,steamserver.net,DIRECT
```

保存后重新激活当前订阅，让 Steam 建立新的登录连接。我在复测时让旧的控制连接单独重连。日常操作可以从托盘退出 Steam 后再启动，然后继续原来的下载。重新连接期间，下载可能短暂停顿。

游戏下载仍按 CDN 域名分流。下面是这次用到的下载规则，其中三个境内 CDN 来自同机实际下载记录。已有相同规则时，确认它们的匹配顺序即可。

```yaml
- DOMAIN-SUFFIX,steamcontent.com,DIRECT
- DOMAIN,steampipe.akamaized.net,DIRECT
- DOMAIN,dl.steam.clngaa.com,DIRECT
- DOMAIN,st.dl.eccdnx.com,DIRECT
- DOMAIN,xz.pphimalayanrt.com,DIRECT
```

TUN 开启时，直连流量也会留在 Clash Verge 的连接表里。判断流量有没有经过代理节点时，看出口是否为 `DIRECT`。

## 复测结果

我保留了同一个中国大陆下载区，用正在下载的同一个游戏做对照。

| 核对项 | 调整控制连接前 | 重连后 |
| --- | --- | --- |
| Steam 登录连接 | 命中 `Proxy` | 命中 `steamserver.net` 直连规则 |
| Steam 控制台 `IPCountry` | `JP` | `CN` |
| 实际下载来源 | 香港和东京节点 | 三个中国大陆 CDN 开始传输，共下载约 2.07 GB |
| 商店和社区 | 通过订阅的 `Proxy` 策略访问 | 两个入口仍走 `Proxy`，HTTPS 请求均返回 HTTP 200 |

重连后，Steam 日志记录到一次 **503.6 Mbps** 的总下载速率，约合 63 MB/s，和 500 Mbps 套餐的标称值接近。调整前，港日节点也曾短时跑到约 432 Mbps，两段速率还受节点负载和采样时段影响。这次判断依靠的是登录地区、实际传输的数据源和出口先后变化。测速结果只代表这台机器的这轮下载。

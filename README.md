# BOOS DDNS Manager — Universal Edition

`v1.0.0-dev.1` | DDNS-01-B2 | **develop 測試版，未正式發布**

通用 Linux Cloudflare DDNS 管理工具。無固定 Server、地區、VPS 供應商、域名或雲端帳戶限制；每台主機獨立設定。預設 dual（IPv4 + IPv6）、60 秒週期、開機自啟、保護舊版 DDNS。適用於裝有 systemd、Python 3.9+、Bash、curl、iproute2 及 HTTPS CA 憑證嘅 Linux（Debian、Ubuntu、Rocky、AlmaLinux 等為兼容目標，未全部實機驗證）。x86_64 / ARM64 無特殊二進制依賴。不支援無 systemd 嘅容器、Windows 或 OpenWrt／iStoreOS 直接安裝；唔會自動安裝套件或改網絡設定。

## 1. 唯讀測試（預設）

已下載並檢閱程式碼後，在任何候選 Linux Server：
```bash
bash dry-run.sh
bash install.sh --dry-run
```
完整下載方式（需 git 與連線）：
```bash
git clone --branch develop --single-branch https://github.com/bengame01/boos-ddns-manager.git
cd boos-ddns-manager
sudo bash install.sh --dry-run
```
基本檢查為系統/依賴/既有服務；完整 preflight 另外讀取常見 cron、process 及 systemd。退出碼 2 或非 0 表示需人工核實，不代表已安裝。只從可信且已檢查嘅 commit 執行，不建議以 root 直接 curl | bash。

## 2. 明確批准後先安裝（本階段未在任何正式 VPS 執行）

```bash
sudo bash install.sh --install
```
安裝只建立自身目錄、空設定、獨立 launcher、專用 systemd service / timer，並 enable --now timer。唔安裝任何第三方套件、唔改防火牆、唔改 BBR、唔重啟其他服務、唔改原有 `boos` 指令。偵測到舊 DDNS 或目的路徑衝突就停止。安裝與升級分開；dev.1 不支援覆蓋安裝／自動遷移。

- 程式：`/opt/boos-ddns-manager/`
- 管理：`/usr/local/bin/boos-ddns`
- 設定：`/etc/boos-ddns-manager/config.json` (root-only 0600；目錄 0700)
- Timer：`boos-ddns-manager.timer`；第一次開機後約 30 秒，之後每次執行完約 60 秒再次檢查（不重疊）。空設定不接觸 DNS。

## 3. 新增 DNS（只管理已有記錄）

1. 在 Cloudflare 控制台預先確認要管理嘅 A／AAAA 各只有一條，並記下 Zone ID。
2. 建立最小權限 API Token（指定 Zone 的 DNS Edit 權限；不使用 Global API Key），不要把 Token 寫入 GitHub、命令列或對話。
3. `sudo boos-ddns` 開啟管理選單，或：
```bash
sudo boos-ddns add host.example.net YOUR_ZONE_ID --mode dual
# 只有 IPv4：--mode v4
# 只有 IPv6：--mode v6
sudo boos-ddns list
sudo boos-ddns dry-run
sudo boos-ddns status
sudo boos-ddns logs
```
新增使用隱藏 Token 輸入、唯一記錄 GET 核對以及 IP / DNS Dry Run。只有測試通過及輸入 yes 才寫入本機設定，之後 timer 會自動更新。每個域名/Zone 可用各自 Token；上限 50 條記錄。Dual 可逐域選擇 v4/v6/dual。禁止自動建立未存在嘅 DNS 記錄；不修改 Proxy、TTL、名稱或其他 metadata（只 PATCH content）。
如多網卡有多個穩定全球 IPv6，先 `sudo boos-ddns ipv6-interface eth0` 指定實際網卡；仍有多個候選則拒絕 AAAA 寫入。

## 4. 保護政策

- IPv4：兩個 HTTPS 公網 IP 來源需要一致；只接受公網地址。NAT/CGNAT 出口可被偵測，但 DDNS 本身無法開通入站。
- IPv6：只接受唯一可用穩定全球 IPv6，排除 temporary/deprecated/tentative 等；用該地址指定出站介面驗證外部 IP 一致。無 IPv6 或多候選時只跳過 AAAA，不破壞 IPv4。
- 每次讀取唯一 DNS 記錄後，只在 IP 改變時送 content PATCH；記錄 ID 改變或重複、API 出錯時保留原記錄，下個週期重試。不刪除 DNS。
- 保留現有 /etc/bens-hkt-ddns、/opt/boos-ddns、/etc/boos-ddns.env 等舊版路徑；檢查其他 DDNS units、常見 cron 和程序。發現可疑舊版會阻止安裝/更新，不停止舊服務、不讀取或遷移舊 Token。外部 Server、容器或自訂腳本可能逃過偵測；同一 Record ID 必須由一台管理器獨家管理。
- 只使用 HTTPS；Cloudflare API 直連、不轉送 Token、不印出 Token。設定和鎖檔限 root。不要公開備份或設定檔。舊版自動遷移、備份還原、升級及解除安裝功能留待獨立驗收。

## 5. 暫停及測試

```bash
sudo systemctl disable --now boos-ddns-manager.timer
sudo systemctl stop boos-ddns-manager.service
# 要重新啟用前，先核對 Dry Run
sudo boos-ddns dry-run
sudo systemctl enable --now boos-ddns-manager.timer
```
暫停只針對 BOOS DDNS Manager 自己嘅新服務，保留 DNS 和設定。不要移除舊 DDNS。

開發機測試（無需 Token、網絡或 root）：
```bash
python3 -m unittest discover -s tests -v
for f in install.sh dry-run.sh boos-ddns.sh; do bash -n "$f" || exit; done
```
API 基於 Cloudflare 官方 [List DNS Records](https://developers.cloudflare.com/api/dns/records/methods/list/) 和 [Update DNS Record](https://developers.cloudflare.com/api/dns/records/methods/edit/)。本地測試使用 mock；真實 Cloudflare API、systemd timer、不同發行版及 ARM64 仍需在測試機驗證。未部署任何正式 Server。

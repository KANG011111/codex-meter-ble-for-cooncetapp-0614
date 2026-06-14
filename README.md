# Codexmeter

Codexmeter 是一個原型專案，包含 M5Stack StickS3 韌體與本地 Codex plugin，可把
StickS3 變成一個放在桌上的 Codex 使用量監視器。

裝置會透過 BLE 顯示：

- GIF 寵物
- 5 小時使用量進度條
- 7 天使用量進度條
- 重置倒數
- 即時狀態切換，例如 `busy`、`idle`、`completed`、`attention`、`dizzy`、`heart`、`sleep`

這個專案是 Anthropic
[`claude-desktop-buddy`](https://github.com/anthropics/claude-desktop-buddy)
的個人分支，核心方向改成以 Codex、M5Stack StickS3、GIF 寵物與本地使用量橋接為主。

<p align="center">
  <img src="docs/codex-usage-stick-landscape.jpeg" height="500" alt="Codex Usage Stick landscape dashboard">
  <img src="docs/codex-usage-stick-portrait.gif" height="500" alt="Codex Usage Stick portrait dashboard animation">
</p>

## 顯示內容

- GIF 寵物區
- `CODEX USAGE` 標題，狀態為 `LIVE` 或 `WAIT`
- `5h` 主使用量視窗
- `7d` 次使用量視窗
- 兩個視窗各自的重置倒數
- 使用量顏色分段：
  - `0-34%`：藍色
  - `35-69%`：綠色
  - `70-100%`：橘色
- 重置倒數顏色分段：
  - `5h`：大於 3 小時為綠色，大於 1 小時為橘色，1 小時內為紅色
  - `7d`：大於 4 天為綠色，大於 2 天為橘色，2 天內為紅色

直式模式會把寵物放在上方；橫式模式會把寵物放在左側、使用量放在右側。

## 硬體

目前測試目標：

```text
M5Stack StickS3 / ESP32-S3
```

## 快速開始

完整安裝步驟請看 [docs/USAGE.md](docs/USAGE.md)。
開始前請先安裝 PlatformIO。

### 1. 編譯與燒錄韌體

```bash
git clone https://github.com/openelab-commits/codex-desktop-buddy.git
cd codex-desktop-buddy
pio run -e m5stack-sticks3
pio run -e m5stack-sticks3 -t upload
pio run -e m5stack-sticks3 -t uploadfs
```

燒錄韌體或上傳檔案系統時，按住左下按鍵進入燒錄模式。
短按兩下關機，短按一下開機。

### 2. 安裝 Codex Plugin

先安裝 Python BLE 相依：

```bash
python3 -m pip install bleak
```

在 Codex 內打開：

```text
Settings -> Plugins -> Add plugin marketplace
```

填入：

```text
Source:
openelab-commits/codex-desktop-buddy

Git ref:
main
```

<p align="center">
  <img src="docs/codex-plugin-add-marketplace.jpeg" width="640" alt="Add the Codex Usage Stick plugin marketplace">
</p>

接著選擇 `Codex Usage Stick Local` 並加入。

<p align="center">
  <img src="docs/codex-plugin-choose-local.jpeg" width="640" alt="Choose Codex Usage Stick Local in Codex plugins">
</p>

如果你是用自己的 fork，`Source` 請改成你自己的 GitHub `owner/repo`。

開一個新的 Codex 視窗，輸入 `$codex-usage-stick`，選擇這個 skill，然後送出：

```text
Help me enable hooks and generate three corresponding hooks: SessionStart, UserPromptSubmit, and PermissionRequest. They need to be triggered both inside and outside the project.
```

正常情況下，Codex 會建立這三個 hooks，並在需要時啟動 BLE bridge。

CLI 備用方式：

先確認 `plugin_hooks` 是否已啟用：

```bash
/Applications/Codex.app/Contents/Resources/codex features list | grep plugin_hooks
```

如果結果不是 `true`，手動啟用：

```bash
/Applications/Codex.app/Contents/Resources/codex features enable plugin_hooks
```

確認 plugin 是否已啟用：

```bash
grep -n 'codex-usage-stick' ~/.codex/config.toml
```

正常應該會看到：

```toml
[plugins."codex-usage-stick@codex-usage-stick-marketplace"]
enabled = true
```

如果沒有，手動加到 `~/.codex/config.toml`：

```toml
[plugins."codex-usage-stick@codex-usage-stick-marketplace"]
enabled = true
```

重啟 Codex。若 Codex 詢問是否信任 hooks，請允許。這些 hooks 只會：

- 啟動本地 BLE bridge
- 把權限請求轉送到 StickS3

不會把資料送到外部伺服器。

CLI 也可直接安裝 marketplace：

```bash
/Applications/Codex.app/Contents/Resources/codex plugin marketplace add openelab-commits/codex-desktop-buddy --ref main
```

### 3. 觸發 BLE Bridge

重啟 Codex 後，先確認電腦藍牙已開啟。
在 Codex 中送出任意訊息，Codex 會嘗試連到硬體，StickS3 應該會顯示配對碼。

首次在新電腦上配對時，如果想手動觸發前景配對流程，可以用：

```bash
python3 ~/.codex/plugins/cache/codex-usage-stick-marketplace/codex-usage-stick/0.4.0/scripts/codex_usage_ble_bridge.py --verbose --state busy
```

StickS3 顯示配對碼後，在電腦上完成配對。硬體開始顯示使用資訊後，可用
`Command-C` / `Ctrl-C` 停掉這個前景測試。

之後在 plugin hook 已信任的專案中送出任意 prompt，hook 應該就會自動啟動 bridge。

檢查 hook 是否有啟動：

```bash
tail -n 20 ~/.codex/codex-usage-bridge/hook.log
```

你應該能看到 `UserPromptSubmit`。

當 Codex 需要權限確認時，StickS3 應該顯示核准面板：

- 按 A：允許
- 按 B：拒絕

如果 StickS3 不在線，Codex 會回退到本機原本的權限確認視窗。

檢查 BLE 傳輸：

```bash
tail -n 40 ~/.codex/codex-usage-bridge/bridge.log
```

正常 log 會看到：

```text
sent {"state":"busy","tokens":...,"primary":...,"secondary":...}
```

### 4. macOS LaunchAgent 常駐模式

在某些 macOS 環境裡，若 BLE 是從 `Codex.app` 內部責任鏈直接啟動，Python bridge
可能會因為 TCC 隱私規則被系統中止。常見錯誤會像這樣：

```text
Termination Reason: Namespace TCC
This app has crashed because it attempted to access privacy-sensitive data
without a usage description.
```

如果你遇到這種情況，建議不要依賴 plugin 的 `start_bridge.py --supervise`，
而改用 `launchd` 管理的常駐 bridge。這個 repo 已經內建：

- `launchagents/com.wangeva.codex-body-ble.plist`
- `scripts/run_codex_body_ble_launchagent.sh`

這個模式會讀取 `~/.codex/codex-usage-bridge/config.json`，並在使用者登入後直接啟動
BLE bridge，避開 `Codex.app` 的 TCC 責任鏈。

安裝方式：

```bash
mkdir -p ~/.codex/codex-usage-bridge ~/Library/LaunchAgents
cp scripts/run_codex_body_ble_launchagent.sh ~/.codex/codex-usage-bridge/
chmod +x ~/.codex/codex-usage-bridge/run_codex_body_ble_launchagent.sh
cp launchagents/com.wangeva.codex-body-ble.plist ~/Library/LaunchAgents/
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.wangeva.codex-body-ble.plist
launchctl kickstart -k gui/$(id -u)/com.wangeva.codex-body-ble
```

檢查狀態：

```bash
launchctl print gui/$(id -u)/com.wangeva.codex-body-ble
tail -n 60 ~/.codex/codex-usage-bridge/launchagent.err.log
```

如果你的環境裡有多個支援 NUS 的 BLE 裝置，建議在第一次成功連線後把目標鎖定到裝置：

```json
{
  "name": "Codex-XXXX",
  "address": "YOUR-COREBLUETOOTH-DEVICE-UUID",
  "interval": 5.0,
  "scan_timeout": 15.0,
  "restart_delay": 5.0,
  "verbose": true,
  "no_approval_proxy": true,
  "external_bridge": true
}
```

補充說明：

- `name` 是 StickS3 廣播出來的裝置名稱
- `address` 在 macOS 上可以是 CoreBluetooth device UUID，不一定是 MAC 形式
- `external_bridge: true` 代表 plugin hook 不再從 `Codex.app` 內直接啟動 BLE
  bridge，而是交給 `LaunchAgent` 常駐程序管理
- 若只靠名稱掃描會誤抓其他 NUS 裝置，請優先設定 `address`
- 通常在第一次成功連線後，可從 `bluetoothd` 系統 log 找到正確的裝置 UUID

### 5. 一鍵重連

這個 repo 也附帶兩個手動重連入口：

- `scripts/reconnect_codex_body_ble.command`
- `scripts/reconnect_codex_body_ble_standalone.sh`

建議做法：

- `.command` 適合直接複製到桌面後雙擊執行
- `reconnect_codex_body_ble_standalone.sh` 適合被 `.app` 或 AppleScript 包裝呼叫

這兩個腳本都會先檢查 `LaunchAgent` 是否已載入；已存在時只做 `kickstart -k`，
不存在時才 `bootstrap`，避免不必要的 `bootout` 導致 agent 狀態混亂。

這個腳本會：

- 重新啟動 `com.wangeva.codex-body-ble`
- 重啟 BLE bridge
- 在 Terminal 顯示最新 bridge log

### 6. 把 Stick 換到另一台電腦

StickS3 走的是 BLE，不是 Wi-Fi。
要把同一支 StickS3 換到另一台電腦，請先在舊電腦停掉 bridge 或關掉 Codex：

```bash
cd codex-desktop-buddy
python3 plugins/codex-usage-stick/scripts/start_bridge.py --stop
```

然後在新電腦上安裝 plugin、信任 hooks，再送出任意 prompt。
`UserPromptSubmit` hook 會自動啟動本地 bridge 並連到 StickS3。

如果沒有連上，請重啟 StickS3，然後查看新電腦的 bridge log：

```bash
tail -n 80 ~/.codex/codex-usage-bridge/bridge.log
```

同一時間 StickS3 最好只連到一台電腦。
如果舊電腦還在跑 bridge，新電腦可能看得到裝置，但搶不到 BLE 連線。

## 目前狀態

這是一個可用中的原型。

已驗證：

- M5Stack StickS3 韌體可正常編譯與燒錄
- 裝置可用 `Codex-XXXX` 名稱做 BLE 廣播
- macOS 可把 Codex 使用量封包送到 StickS3
- 直式使用量儀表板
- 橫式使用量儀表板
- 透過小型 canvas 做橫式 GIF 顯示，避免直接畫 LCD 太慢
- 本地 Codex plugin 可在 `SessionStart` 與 `UserPromptSubmit` 啟動
- 本地 `PermissionRequest` hook 可轉送到 StickS3
- StickS3 可處理 Codex 權限請求的允許 / 取消
- hook 診斷與 bridge 診斷流程

仍在進行中：

- 更完整、可公開使用的 pet 生成流程

## 封包格式

bridge 透過 BLE 傳送精簡 JSON：

```json
{
  "state": "busy",
  "tokens": 57832,
  "primary": 1,
  "secondary": 16,
  "primary_resets_at": 1778673005,
  "secondary_resets_at": 1779159360,
  "now": 1778671200
}
```

| 欄位 | 說明 |
| --- | --- |
| `state` | 寵物狀態：`busy`、`idle`、`completed`、`attention`、`dizzy`、`heart`、`sleep` |
| `tokens` | bridge 讀到的總 token 使用量 |
| `primary` | 5 小時使用量百分比 |
| `secondary` | 7 天使用量百分比 |
| `primary_resets_at` | 主視窗重置 Unix timestamp |
| `secondary_resets_at` | 次視窗重置 Unix timestamp |
| `now` | 傳送端時間 |

## GIF 角色包格式

角色包是一個資料夾，裡面包含 `manifest.json` 和各狀態 GIF。

各狀態意義：

| 狀態 | 說明 |
| --- | --- |
| `sleep` | 很久沒有使用 Codex |
| `idle` | 一般待機 |
| `busy` | Codex 正在運作 |
| `attention` | Codex 發出權限請求 |
| `completed` | 任務完成 |
| `celebrate` | 保留給寵物升級，目前未呼叫 |
| `dizzy` | 搖晃裝置觸發 |
| `heart` | 正常畫面按 B 觸發 |

範例：

```json
{
  "name": "Mao",
  "states": {
    "sleep": "sleep.gif",
    "idle": ["idle_0.gif", "idle_1.gif"],
    "busy": "busy.gif",
    "attention": "attention.gif",
    "completed": "completed.gif",
    "celebrate": "celebrate.gif",
    "dizzy": "dizzy.gif",
    "heart": "heart.gif"
  }
}
```

角色資料夾放在 `data/characters/`，例如：

```text
codex-desktop-buddy/data/characters/Mao/
```

更新寵物素材後，在 `codex-desktop-buddy` 目錄執行：

```bash
pio run -e m5stack-sticks3 -t uploadfs
```

燒錄韌體或上傳檔案系統時，按住左下按鍵進入燒錄模式。
短按兩下關機，短按一下開機。

建議的原始動畫規格：

- 144x156 frame
- 透明背景
- 各狀態角色造型一致
- 不要把文字、UI、陰影或複雜背景畫進 GIF
- 檔案大小要控制在 LittleFS 可接受範圍內

## 疑難排解

完整排查流程請看 [docs/USAGE.md](docs/USAGE.md#troubleshooting)。

常用檢查指令：

```bash
python3 plugins/codex-usage-stick/scripts/start_bridge.py --status
tail -n 20 ~/.codex/codex-usage-bridge/hook.log
tail -n 40 ~/.codex/codex-usage-bridge/bridge.log
```

如果 Codex 提示 hook 是 async warning，請更新到這個版本。這個 repo 內的 hooks
是同步設計，只負責快速啟動背景 bridge。

如果首次藍牙配對失敗，或 bridge log 出現：

```text
Peer removed pairing information
```

請重設 macOS 的 BLE 配對紀錄：

1. 打開 macOS `System Settings -> Bluetooth`
2. 找到 `Codex-XXXX`
3. 選擇 `Forget This Device`
4. 把 Mac 藍牙關掉再打開
5. 重啟 StickS3
6. 回到 Codex 送出 prompt 讓 plugin 重新連線

如果 plugin bridge 在 macOS 上因 TCC 隱私錯誤而崩潰，請改用上面的
LaunchAgent 常駐方案。這會把 BLE bridge 從 `Codex.app` 的責任鏈切出去，
比較適合作為日常穩定使用方式。

## 致謝

Made by OpenELAB Cris.

Forked from the Claude Desktop Buddy reference firmware by Felix Rieseberg and
Anthropic.

## 授權

此分支沿用上游專案授權，請參考 [LICENSE](LICENSE)。

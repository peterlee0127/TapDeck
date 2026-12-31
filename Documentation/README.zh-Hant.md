<p align="center">
  <img src="../Resources/AppIcon.png" width="112" alt="">
</p>
<h1 align="center">TapDeck</h1>
<p align="center">
  <strong>在 Mac 觸控板上三指輕點，就能按下滑鼠中鍵。</strong><br>
  自訂輕點與按壓手勢，快速查看檔案、切換 App 或打開 Mission Control。
</p>
<p align="center">
  <a href="https://github.com/peterlee0127/MacOS-clicker/releases/latest"><strong>下載 macOS 版</strong></a> ·
  <a href="https://tapdeck.peterlee.app/">官方網站</a> ·
  <a href="../README.md">English</a>
</p>

<p align="center">
  <img src="Screenshots/gestures-zh-Hant.png" width="620" alt="TapDeck 深色模式的手勢設定，三指輕點與三指實體按壓均設為滑鼠中鍵">
</p>

## 第一次使用

1. 從 [GitHub Releases](https://github.com/peterlee0127/MacOS-clicker/releases) 下載 DMG，將 **TapDeck** 拖到「應用程式」後開啟。
2. 點選「打開系統設定」，到「隱私權與安全性 → 輔助使用」允許 TapDeck 監聽點按並送出滑鼠和鍵盤事件。
3. 切到「測試」，用三根手指輕點觸控板。你會看到落指位置和「三指輕點」的累計次數。測試期間不會執行指定的動作。
4. 關閉設定視窗，回到瀏覽器，在連結上三指輕點試試看。支援滑鼠中鍵的瀏覽器會在新分頁打開連結。

需要 **macOS 14 Sonoma 或更新版本**，搭配 Mac 內建觸控板或 Apple Magic Trackpad。多指實體按壓需要壓力感測功能，單指用力按壓則需要 Force Touch。

## 預設手勢

| 手指數 | 輕點 | 實體按壓 |
| --- | --- | --- |
| 單指 | — | 用力按壓 → 快速查看 |
| 雙指 | 關閉 | 關閉 |
| 三指 | 滑鼠中鍵 | 滑鼠中鍵 |
| 四指 | Mission Control | 關閉 |

雙指手勢預設關閉，保留 macOS 原有的輔助按鈕操作。在「手勢」選擇動作即可啟用，關閉右側開關仍會保留原本的設定。你可以指定滑鼠左鍵、中鍵、右鍵、快速查看、Mission Control、App Exposé、顯示桌面，或選擇一個 App 來開啟或切換到前景。

- **輕點常常沒反應**，可以拉長「最長輕點時間」，或提高「移動容許範圍」。「重設靈敏度」只會恢復 360 ms 和 4.5% 兩個預設值。
- **暫時停用手勢**，可從選單列開關手勢辨識。「一般」還能設定觸覺回饋、登入時自動啟動和選單列圖示。
- **隱藏圖示後要再開啟設定**，從 Finder 或 Spotlight 打開 TapDeck 即可。關閉視窗後會繼續在背景執行，按 ⌘Q 可完全結束。

<p align="center">
  <img src="Screenshots/test-zh-Hant.png" width="48%" alt="測試頁顯示三個觸控點和每種手勢的辨識次數">
  <img src="Screenshots/diagnostics-zh-Hant.png" width="48%" alt="診斷頁可搜尋手勢和監聽事件">
  <br><sub>開發版畫面使用示範觸控資料與紀錄，已發佈版本的介面可能略有不同。</sub>
</p>

## 常見問題

| 狀況 | 處理方式 |
| --- | --- |
| 三指輕點同時觸發查詢 | 到「系統設定 → 觸控式軌跡板」調整「查詢與資料偵測器」手勢。 |
| 喚醒後暫時無法辨識 | TapDeck 會自動重試。也可以檢查觸控板連線後，按「重新連線」。 |
| 測試有反應，實際使用卻沒動作 | 離開「測試」，確認「一般」的辨識開關、個別手勢開關與指定動作。 |
| 仍然提示需要輔助使用權限 | 核對授權的 App 版本。必要時從「診斷 → 權限與維護」重設輔助使用權限，再重新授權。 |

「診斷」中的執行紀錄預設關閉。啟用後最多在記憶體保留最近 1,000 筆事件，可依類別或內容搜尋，再拷貝搜尋結果。停用後既有紀錄會保留到手動清除或結束程式。動作請求只能確認 TapDeck 已發出指令。

## 隱私與相容性

觸控辨識在 Mac 上完成，沒有網路請求、分析或雲端服務。介面會依照 macOS 偏好的語言顯示英文或繁體中文。

TapDeck 使用 Apple 私有的 `MultitouchSupport.framework` 取得全域觸控資料，並透過 Core Graphics 傳送滑鼠與鍵盤事件。App 從 GitHub 直接發佈，macOS 更新可能影響辨識功能。

## 建置與測試

用 Xcode 開啟 `TapDeck.xcodeproj`，選擇 **TapDeck (Direct)** 和自己的簽署團隊，按 ⌘R 執行。開發版 **TapDeck Dev** 使用獨立的偏好設定與輔助使用授權，並停用登入時自動啟動。

```sh
swift build -c release
swift test
```

另見[命令列建置步驟](../README.md#build-and-run)、[字串目錄](../Resources/Localizable.xcstrings)、[網站說明](../website/README.md)和[簽署與公證流程](../RELEASING.md)。

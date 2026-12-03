# 🕵️‍♂️ 神秘案件：證物重組與推理檔案 (Mystery Case: Evidence & Deduction)

一款以**黑色電影偵探風格（Noir Detective）**打造的 SwiftUI 推理解謎遊戲。玩家將化身特派偵探，在倒數計時的壓力下審閱監視器畫面、鑑識報告與門禁刷卡紀錄，從證詞矛盾中拼湊出「犯案時間軸、逃逸車輛、工具數量與潛入手法」，最終鎖定真兇並蓋章結案。

---

## ✨ 遊戲特色與核心玩法

* **多宗獨立懸案劇本**：內建 `CASE #09`、`CASE #14`、`CASE #21` 三組完整案件與獨立解答，支援首頁手動切換卷宗或破案後自動挑戰下一案。
* **三階段沉浸式辦案流程**：
  1. **首頁（偵探事務所大廳）**：檢視機密卷宗簡報、案件難度、調查時限與歷史最高破案紀錄。
  2. **階段一 & 二（現場勘查與證物重組）**：展開鑑識報告、星號標記關鍵矛盾點、撰寫偵探隨手筆記，並透過多選膠囊、選單與微調器還原案發經過。
  3. **階段三（最終審訊與指認）**：比對三位嫌疑人的不在場證明與證物落差，透過結案報告參數核對單做最後確認，點擊「指認兇手並蓋章結案」。
* **即時倒數計時與動態回饋**：採用 `TimelineView` 驅動每秒倒數（最後 30 秒紅色心跳警示），搭配蓋章彈性動畫、推理進度條與即時評分系統。
* **雙軌音效與懸疑背景音樂（BGM）**：支援自訂外部音檔（`detective_bgm.mp3`），未放入音檔時亦內建即時合成的黑色電影低音氛圍配樂與鐘擺滴答音效。

---

## 🛠️ 技術架構與功能對應

本專案採用現代 SwiftUI 宣告式架構與跨平台相容設計（支援 iOS / iPadOS 與 macOS）：

| 技術 / 功能項目 | 實作方式與說明 |
| :--- | :--- |
| **狀態管理 (`@Observable`)** | 使用 Swift Observation framework 封裝 `DetectiveGameEngine` 與 `SoundEffectManager` 管理全局遊戲狀態。 |
| **環境依賴注入 (`@Environment`)** | 於根視圖注入 `.environment(engine)`，讓首頁、勘查頁、指認頁與各彈窗共用單一真實來源。 |
| **多頁面與彈窗導覽** | 結合 `NavigationStack` 進行三階段切換；使用 `fullScreenCover`（macOS 為 `sheet`）呈現結案報告，以 `sheet` 開啟設定、教學與排行榜。 |
| **計時與非同步節奏** | 使用 `TimelineView(.periodic)` 處理每秒倒數計時，並透過 `Task.sleep` 實現提交卷宗時的比對延遲節奏。 |
| **資料持久化 (`@AppStorage`)** | 破案成績與剩餘時間自動編碼為 JSON 儲存於本機，維持前 10 名高分排行榜。 |
| **視覺主題與背景抽換** | 支援自訂圖片背景（`detective_bg`）以及程式繪製的「午夜偵探書桌」、「暗房證物牆」三種氛圍主題。 |

---

## 🚀 環境需求與執行方式

1. **開發環境**：Xcode 15.0+ / Swift 5.9+（建議 iOS 17.0+ 或 macOS 14.0+）。
2. **開啟專案**：
   ```bash
   git clone <your-repository-url>
   open Detective.xcodeproj
   ```
3. 選用自訂素材（可選）：
背景圖片：將偵探背景圖加入 Assets.xcassets 並命名為 detective_bg。
背景音樂 / 音效：將 detective_bgm.mp3（或 clue_tap.wav、case_stamp.wav、case_solved.wav、case_wrong.wav）拖入專案並勾選 Target Membership；若未加入外部音檔，系統將自動啟用內建合成音效與氛圍配樂。
按下 Cmd + R 即可於模擬器或實機啟動遊戲。
📂 專案結構
```
Detective/
├── DetectiveApp.swift      # App 進入點
├── ContentView.swift       # 資料模型、@Observable 遊戲引擎、BGM 管理器與三階段完整 UI
└── Assets.xcassets/        # AppIcon 與自訂背景素材 (detective_bg)
```

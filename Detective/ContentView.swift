//
//  ContentView.swift
//  Detective
//
//  Created by Kate on 2026/11/29.
//

import SwiftUI
import AVFoundation
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - 1. 偵探視覺主題與顏色系統
enum DetectiveTheme: String, CaseIterable, Identifiable {
    case customImage = "自訂圖片 (detective_bg)"
    case noirDesk = "午夜偵探書桌"
    case evidenceBoard = "暗房證物牆"

    var id: String { rawValue }
}

enum GameScreen: Hashable {
    case home
    case investigation // 階段一 & 階段二
    case accusation    // 階段三
}

extension Color {
    static let detectiveGold = Color(red: 0.85, green: 0.68, blue: 0.32)
    static let detectivePaper = Color(red: 0.13, green: 0.12, blue: 0.11).opacity(0.90)
    static let detectivePaperLight = Color(red: 0.18, green: 0.16, blue: 0.14).opacity(0.92)
    static let detectiveBorder = Color(red: 0.85, green: 0.68, blue: 0.32).opacity(0.30)
    static let detectiveChipBg = Color.white.opacity(0.08)
}

// MARK: - 2. 案件劇本與資料模型

struct CaseScenario: Identifiable {
    let id: String
    let caseNumber: String
    let title: String
    let securityLevel: String
    let briefing: String
    let evidences: [CaseEvidence]
    let suspectProfiles: [SuspectProfile]
    let truthDays: Set<String>
    let truthCarColor: String
    let truthWeaponCount: Int
    let truthMethod: String
    let truthSuspect: String
}

struct CaseEvidence: Identifiable {
    let id: String
    let code: String
    let title: String
    let category: String
    let summary: String
    let detail: String
}

struct SuspectProfile: Identifiable {
    let id: String
    let name: String
    let role: String
    let alibi: String
    let keyClueNote: String
    let avatarSymbol: String
}

struct DeductionDraft: Equatable {
    var stalkingDays: Set<String> = []
    var escapeCarColor: String = "未選擇"
    var weaponCount: Int = 1
    var motiveOrMethod: String = "未選擇"
    var suspectName: String = ""
    var detectiveNote: String = ""
}

struct LeaderboardEntry: Identifiable, Codable, Comparable {
    let id: UUID
    let caseNumber: String
    let suspect: String
    let score: Int
    let remainingSeconds: Int
    let date: Date

    static func < (lhs: LeaderboardEntry, rhs: LeaderboardEntry) -> Bool {
        if lhs.score != rhs.score { return lhs.score > rhs.score }
        return lhs.remainingSeconds > rhs.remainingSeconds
    }
}

struct VerdictResult: Equatable {
    let isSolved: Bool
    let score: Int
    let feedbackItems: [String]
}

enum ActiveSheet: Identifiable {
    case settings
    case tutorial
    case leaderboard

    var id: Int { hashValue }
}

// MARK: - 音效與背景音樂（BGM）管理器
@Observable
final class SoundEffectManager {
    var isSoundEnabled: Bool = true
    var isBgmEnabled: Bool = true {
        didSet {
            if isBgmEnabled {
                startBGM()
            } else {
                stopBGM()
            }
        }
    }
    var bgmVolume: Float = 0.45 {
        didSet {
            bgmPlayer?.volume = bgmVolume
        }
    }

    private var sfxPlayer: AVAudioPlayer?
    private var bgmPlayer: AVAudioPlayer?

    enum Cue: String {
        case tap = "clue_tap"
        case submit = "case_stamp"
        case success = "case_solved"
        case failure = "case_wrong"
    }

    init() {
        configureAudioSession()
        startBGM()
    }

    private func configureAudioSession() {
        #if canImport(UIKit)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
    }

    // 啟動循環背景音樂（優先讀取 detective_bgm.mp3 / .wav，無檔案時自動合成懸疑氛圍音）
    func startBGM() {
        guard isBgmEnabled else { return }
        if bgmPlayer?.isPlaying == true { return }

        if let url = Bundle.main.url(forResource: "detective_bgm", withExtension: "mp3")
            ?? Bundle.main.url(forResource: "detective_bgm", withExtension: "wav")
            ?? Bundle.main.url(forResource: "detective_bgm", withExtension: "m4a"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.numberOfLoops = -1
            player.volume = bgmVolume
            player.prepareToPlay()
            player.play()
            bgmPlayer = player
            return
        }

        // 若尚未放入外部音檔，即時生成一段 8 秒無縫循環的黑色電影懸疑低音氛圍 WAV
        if let synthData = Self.generateNoirAmbientWAV(),
           let player = try? AVAudioPlayer(data: synthData) {
            player.numberOfLoops = -1
            player.volume = bgmVolume
            player.prepareToPlay()
            player.play()
            bgmPlayer = player
        }
    }

    func stopBGM() {
        bgmPlayer?.stop()
        bgmPlayer = nil
    }

    func play(_ cue: Cue) {
        guard isSoundEnabled else { return }
        if let url = Bundle.main.url(forResource: cue.rawValue, withExtension: "wav")
            ?? Bundle.main.url(forResource: cue.rawValue, withExtension: "mp3"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            sfxPlayer = player
            player.play()
            return
        }
        switch cue {
        case .tap: AudioServicesPlaySystemSound(1104)
        case .submit: AudioServicesPlaySystemSound(1057)
        case .success: AudioServicesPlaySystemSound(1025)
        case .failure: AudioServicesPlaySystemSound(1053)
        }
    }

    // 程式合成：黑色電影懸疑氛圍（D 小調大提琴低音 + 鐘擺滴答脈動）
    private static func generateNoirAmbientWAV() -> Data? {
        let sampleRate = 22050
        let durationSeconds = 8
        let totalSamples = sampleRate * durationSeconds
        var pcmData = Data(capacity: totalSamples * 2)

        for i in 0..<totalSamples {
            let t = Double(i) / Double(sampleRate)
            // 兩段和弦交替（前 4 秒 Dm，後 4 秒 Bbmaj7/A 懸疑張力）
            let isSecondHalf = t >= 4.0
            let bassFreq = isSecondHalf ? 65.41 : 73.42      // C2 / D2 低音
            let padFreq1 = isSecondHalf ? 220.00 : 220.00    // A3
            let padFreq2 = isSecondHalf ? 261.63 : 293.66    // C4 / D4
            let tensionFreq = isSecondHalf ? 329.63 : 349.23 // E4 / F4

            // 緩慢呼吸感包絡線
            let lfo = 0.65 + 0.35 * sin(2.0 * .pi * 0.25 * t)

            // 每秒輕微鐘擺滴答聲（增加偵探倒數緊張感）
            let beatPhase = t.truncatingRemainder(dividingBy: 1.0)
            let tickEnv = exp(-beatPhase * 45.0)
            let tick = sin(2.0 * .pi * 880.0 * beatPhase) * tickEnv * 0.12

            let bass = sin(2.0 * .pi * bassFreq * t) * 0.38
            let pad = (sin(2.0 * .pi * padFreq1 * t) * 0.16
                     + sin(2.0 * .pi * padFreq2 * t) * 0.14
                     + sin(2.0 * .pi * tensionFreq * t) * 0.10) * lfo

            // 頭尾 0.15 秒淡入淡出避免循環爆音
            let edgeFade = min(1.0, min(t / 0.15, (Double(durationSeconds) - t) / 0.15))
            let mixed = max(-0.95, min(0.95, (bass + pad + tick) * edgeFade))
            var sampleInt16 = Int16(mixed * 32767.0).littleEndian
            withUnsafeBytes(of: &sampleInt16) { pcmData.append(contentsOf: $0) }
        }

        // 組裝標準 16-bit Mono WAV 標頭
        let dataSize = UInt32(pcmData.count)
        let chunkSize = 36 + dataSize
        var header = Data()
        header.append("RIFF".data(using: .ascii)!)
        header.append(contentsOf: withUnsafeBytes(of: chunkSize.littleEndian) { Array($0) })
        header.append("WAVE".data(using: .ascii)!)
        header.append("fmt ".data(using: .ascii)!)
        header.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) }) // PCM
        header.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Array($0) }) // Mono
        header.append(contentsOf: withUnsafeBytes(of: UInt32(sampleRate).littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: UInt32(sampleRate * 2).littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: UInt16(2).littleEndian) { Array($0) })
        header.append(contentsOf: withUnsafeBytes(of: UInt16(16).littleEndian) { Array($0) })
        header.append("data".data(using: .ascii)!)
        header.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Array($0) })
        header.append(pcmData)
        return header
    }
}

// MARK: - 3. @Observable 遊戲狀態引擎（內建 3 組完整案件）

@Observable
final class DetectiveGameEngine {
    var currentScreen: GameScreen = .home
    var activeSheet: ActiveSheet?
    var showVerdictCover: Bool = false

    var totalDuration: Int = 240
    var remainingSeconds: Int = 240
    var deadline: Date = .now.addingTimeInterval(240)
    var isTimerRunning: Bool = false
    var isGameOver: Bool = false
    var isEvaluating: Bool = false
    var verdict: VerdictResult?
    var selectedTheme: DetectiveTheme = .customImage

    var currentCaseIndex: Int = 0

    var flaggedEvidenceIDs: Set<String> = []
    var expandedEvidenceIDs: Set<String> = []

    var draft = DeductionDraft()
    let availableDays = ["週一", "週二", "週三", "週四", "週五"]
    let carColors = ["未選擇", "霧面黑", "珍珠白", "深酒紅", "銀灰色"]
    let methods = [
        "未選擇",
        "內鬼配合刷卡門禁潛入",
        "偽造快遞員身分正門進入",
        "從頂樓通風管垂降"
    ]

    let scenarios: [CaseScenario] = [
        CaseScenario(
            id: "case_09",
            caseNumber: "CASE #09",
            title: "《午夜畫廊失竊與密室疑雲》",
            securityLevel: "S",
            briefing: "知名收藏家於週三深夜發現鎮館名畫遭竊，現場無強行破門痕跡，三名相關人員各有說詞。你必須在限時內比對監視器、鑑識報告與門禁紀錄，拼湊出完整作案經過。",
            evidences: [
                CaseEvidence(
                    id: "c09_ev1",
                    code: "EVIDENCE #01",
                    title: "街口監視器 #02 紀錄",
                    category: "時間軸",
                    summary: "發現固定車輛於特定兩晚長時間蹲點",
                    detail: "週二與週四晚間 22:00 被害人皆準時返家；週一、週三晚間 21:10 至 21:55，同一輛「深酒紅色」轎車停在對街逾 40 分鐘，車牌刻意以泥巴遮蔽。"
                ),
                CaseEvidence(
                    id: "c09_ev2",
                    code: "EVIDENCE #02",
                    title: "現場指紋與工具箱清點",
                    category: "作案手法",
                    summary: "門窗無強行破壞痕跡，現場遺留 3 件金屬工具",
                    detail: "書房窗框僅有 2 處輕微試探撬痕，但大門電子鎖無破壞跡象；鑑識小組在現場角落共採集到「3 件」精密金屬工具，與大樓維修室失竊數量吻合。"
                ),
                CaseEvidence(
                    id: "c09_ev3",
                    code: "EVIDENCE #03",
                    title: "門禁刷卡與證詞交叉比對",
                    category: "嫌疑人矛盾",
                    summary: "夜班警衛證詞與後門刷卡時間出現 12 分鐘落差",
                    detail: "夜班警衛林致遠聲稱週三整晚堅守警衛室未曾離開，但後門刷卡紀錄顯示其員工卡於 21:48 刷開後門，且監視器拍到其持有維修室備用鑰匙。"
                )
            ],
            suspectProfiles: [
                SuspectProfile(
                    id: "c09_s1",
                    name: "林致遠（夜班警衛）",
                    role: "大樓夜班保全主管",
                    alibi: "自稱週三晚間 21:00–23:00 都在一樓中控室看監視器。",
                    keyClueNote: "後門門禁紀錄顯示 21:48 刷卡外出，證詞存在明顯矛盾。",
                    avatarSymbol: "shield.lefthalf.filled"
                ),
                SuspectProfile(
                    id: "c09_s2",
                    name: "陳美玲（畫廊策展人）",
                    role: "受害人商業合夥人",
                    alibi: "週三晚間在市中心參加慈善拍賣晚宴，有 15 名賓客作證。",
                    keyClueNote: "雖與受害人有財務糾紛，但當晚具備完整不在場證明。",
                    avatarSymbol: "person.crop.rectangle"
                ),
                SuspectProfile(
                    id: "c09_s3",
                    name: "周柏翰（私人司機）",
                    role: "受害人專屬司機",
                    alibi: "週三晚間 20:30 送受害人返家後即返回宿舍休息。",
                    keyClueNote: "駕駛的是公司配發的「霧面黑」休旅車，與目擊車輛顏色不符。",
                    avatarSymbol: "car.fill"
                )
            ],
            truthDays: ["週一", "週三"],
            truthCarColor: "深酒紅",
            truthWeaponCount: 3,
            truthMethod: "內鬼配合刷卡門禁潛入",
            truthSuspect: "林致遠（夜班警衛）"
        ),

        CaseScenario(
            id: "case_14",
            caseNumber: "CASE #14",
            title: "《古董鐘錶行保險箱蒸發案》",
            securityLevel: "A+",
            briefing: "百年鐘錶行於週五下午營業時段遭人調包保險箱內的三只限量懷錶，店員表示當時並無可疑人物闖入，唯有簽收過一件加急包裹。",
            evidences: [
                CaseEvidence(
                    id: "c14_ev1",
                    code: "EVIDENCE #01",
                    title: "對街超商騎樓攝影機",
                    category: "時間軸",
                    summary: "銀灰色廂型車曾於案發前兩度在對街觀察店員交班",
                    detail: "監視畫面顯示，週二與週五下午 14:20 各有一輛「銀灰色」無標誌廂型車停靠在鐘錶行斜對面，副駕駛座人員持相機拍攝店員交接鑰匙過程。"
                ),
                CaseEvidence(
                    id: "c14_ev2",
                    code: "EVIDENCE #02",
                    title: "櫃檯簽收單與鑑識工具殘留",
                    category: "作案手法",
                    summary: "包裹紙箱夾層發現 2 件磁性解碼器與微型吸盤",
                    detail: "大門與櫥窗皆無破壞痕跡，歹徒穿著偽造的物流制服直接從正門請店員簽收大型空箱，趁店員轉身蓋章時以紙箱夾層中的「2 件」解碼工具開啟保險箱。"
                ),
                CaseEvidence(
                    id: "c14_ev3",
                    code: "EVIDENCE #03",
                    title: "物流單號與通聯紀錄比對",
                    category: "嫌疑人矛盾",
                    summary: "策展人陳美玲聲稱週五全天在工作室，卻被拍到出現在物流轉運站",
                    detail: "快遞公司證實該單號為偽造條碼；基地台定位顯示陳美玲的手機週五下午 14:35 位於鐘錶行旁巷弄，且其帳戶前一日剛購入兩組同型號磁性解碼器。"
                )
            ],
            suspectProfiles: [
                SuspectProfile(
                    id: "c14_s1",
                    name: "林致遠（夜班警衛）",
                    role: "商場日間巡邏員",
                    alibi: "週五下午正在三樓協助處理消防安檢演習，有主管簽到紀錄。",
                    keyClueNote: "全時段在監視器畫面內執勤，無作案時間。",
                    avatarSymbol: "shield.lefthalf.filled"
                ),
                SuspectProfile(
                    id: "c14_s2",
                    name: "陳美玲（畫廊策展人）",
                    role: "古董拍賣顧問",
                    alibi: "自稱週五下午都在郊區工作室整理拍賣圖錄，未曾外出。",
                    keyClueNote: "基地台定位與購買解碼器紀錄直接戳破其不在場證明。",
                    avatarSymbol: "person.crop.rectangle"
                ),
                SuspectProfile(
                    id: "c14_s3",
                    name: "周柏翰（私人司機）",
                    role: "鐘錶行老闆司機",
                    alibi: "週五下午 14:00 載老闆前往機場搭機，15:10 才返回市區。",
                    keyClueNote: "機場高速公路 ETC 扣款紀錄與時間完全吻合。",
                    avatarSymbol: "car.fill"
                )
            ],
            truthDays: ["週二", "週五"],
            truthCarColor: "銀灰色",
            truthWeaponCount: 2,
            truthMethod: "偽造快遞員身分正門進入",
            truthSuspect: "陳美玲（畫廊策展人）"
        ),

        CaseScenario(
            id: "case_21",
            caseNumber: "CASE #21",
            title: "《頂樓私人酒窖毒酒調包案》",
            securityLevel: "SS",
            briefing: "富商在週五晚宴前發現頂樓恆溫酒窖的珍藏紅酒遭人注入微量麻醉劑，酒窖唯一入口的指紋鎖無人開啟紀錄，但天花板排風口螺絲有鬆動。",
            evidences: [
                CaseEvidence(
                    id: "c21_ev1",
                    code: "EVIDENCE #01",
                    title: "別墅後山道路車牌辨識",
                    category: "時間軸",
                    summary: "霧面黑轎車連兩晚深夜駛入別墅後方維修通道",
                    detail: "週四與週五凌晨 01:15，一輛「霧面黑」改裝轎車關閉大燈駛入後山死巷，停留約 50 分鐘後離去，車尾貼有私人車隊通行貼紙。"
                ),
                CaseEvidence(
                    id: "c21_ev2",
                    code: "EVIDENCE #02",
                    title: "通風管道纖維與遺留物清點",
                    category: "作案手法",
                    summary: "酒窖排風口下方發現 4 件攀降與注射工具",
                    detail: "鑑識人員在酒窖排風管內壁採集到尼龍繩摩擦痕，並在酒架後方搜出「4 件」遺留物（垂降鉤、微型起子、針筒與手套），證實兇手自頂樓通風管垂降潛入。"
                ),
                CaseEvidence(
                    id: "c21_ev3",
                    code: "EVIDENCE #03",
                    title: "車輛里程數與手套皮屑比對",
                    category: "嫌疑人矛盾",
                    summary: "私人司機周柏翰聲稱車輛已送廠保養，行車電腦卻顯示深夜行駛紀錄",
                    detail: "周柏翰供稱週四、週五晚間皆在宿舍睡覺，但其保管的備用車行車電腦顯示兩晚凌晨皆有 18 公里行駛紀錄，且垂降鉤上的皮屑 DNA 與其吻合。"
                )
            ],
            suspectProfiles: [
                SuspectProfile(
                    id: "c21_s1",
                    name: "林致遠（夜班警衛）",
                    role: "別墅外圍門衛",
                    alibi: "負責大門崗哨，酒窖位於主屋頂樓且無頂樓鑰匙。",
                    keyClueNote: "大門崗哨每 15 分鐘需按壓巡邏鐘，無空檔前往頂樓。",
                    avatarSymbol: "shield.lefthalf.filled"
                ),
                SuspectProfile(
                    id: "c21_s2",
                    name: "陳美玲（畫廊策展人）",
                    role: "晚宴受邀嘉賓",
                    alibi: "週五傍晚才搭高鐵抵達本市，並有高鐵票根與飯店入住紀錄。",
                    keyClueNote: "案發凌晨人尚在外縣市，不可能出現在後山。",
                    avatarSymbol: "person.crop.rectangle"
                ),
                SuspectProfile(
                    id: "c21_s3",
                    name: "周柏翰（私人司機）",
                    role: "富商貼身司機",
                    alibi: "自稱週四與週五凌晨都在員工宿舍熟睡，車輛停在車庫未動。",
                    keyClueNote: "行車電腦深夜里程與垂降工具皮屑 DNA 皆指向其本人。",
                    avatarSymbol: "car.fill"
                )
            ],
            truthDays: ["週四", "週五"],
            truthCarColor: "霧面黑",
            truthWeaponCount: 4,
            truthMethod: "從頂樓通風管垂降",
            truthSuspect: "周柏翰（私人司機）"
        )
    ]

    var currentScenario: CaseScenario {
        scenarios[currentCaseIndex % scenarios.count]
    }

    var evidences: [CaseEvidence] {
        currentScenario.evidences
    }

    var suspectProfiles: [SuspectProfile] {
        currentScenario.suspectProfiles
    }

    @ObservationIgnored
    @AppStorage("detective_leaderboard_v3") private var leaderboardData: Data = Data()

    var leaderboard: [LeaderboardEntry] {
        get {
            (try? JSONDecoder().decode([LeaderboardEntry].self, from: leaderboardData))?.sorted() ?? []
        }
        set {
            if let encoded = try? JSONEncoder().encode(Array(newValue.sorted().prefix(10))) {
                leaderboardData = encoded
            }
        }
    }

    var sound = SoundEffectManager()

    var stageTwoProgress: Double {
        var completed = 0
        if !draft.stalkingDays.isEmpty { completed += 1 }
        if draft.escapeCarColor != "未選擇" { completed += 1 }
        if draft.weaponCount > 0 { completed += 1 }
        if draft.motiveOrMethod != "未選擇" { completed += 1 }
        return Double(completed) / 4.0
    }

    func selectNextCase() {
        sound.play(.tap)
        currentCaseIndex = (currentCaseIndex + 1) % scenarios.count
    }

    func startNewInvestigation() {
        sound.startBGM()
        sound.play(.submit)
        draft = DeductionDraft()
        flaggedEvidenceIDs = []
        expandedEvidenceIDs = Set(currentScenario.evidences.map(\.id))
        remainingSeconds = totalDuration
        deadline = .now.addingTimeInterval(TimeInterval(totalDuration))
        isGameOver = false
        isEvaluating = false
        verdict = nil
        showVerdictCover = false
        isTimerRunning = true
        currentScreen = .investigation
    }

    func tick(now: Date) {
        guard isTimerRunning && !isGameOver && !showVerdictCover else { return }
        let sec = max(0, Int(deadline.timeIntervalSince(now).rounded(.down)))
        remainingSeconds = sec
        if sec == 0 {
            timeExpired()
        }
    }

    func timeExpired() {
        guard !isGameOver else { return }
        isGameOver = true
        isTimerRunning = false
        sound.play(.failure)
        verdict = VerdictResult(
            isSolved: false,
            score: 0,
            feedbackItems: ["調查時限已到，真兇已銷毀證物並潛逃。"]
        )
        showVerdictCover = true
    }

    func toggleEvidenceFlag(_ id: String) {
        sound.play(.tap)
        if flaggedEvidenceIDs.contains(id) {
            flaggedEvidenceIDs.remove(id)
        } else {
            flaggedEvidenceIDs.insert(id)
        }
    }

    func toggleEvidenceExpand(_ id: String) {
        sound.play(.tap)
        if expandedEvidenceIDs.contains(id) {
            expandedEvidenceIDs.remove(id)
        } else {
            expandedEvidenceIDs.insert(id)
        }
    }

    func toggleStalkingDay(_ day: String) {
        sound.play(.tap)
        if draft.stalkingDays.contains(day) {
            draft.stalkingDays.remove(day)
        } else {
            draft.stalkingDays.insert(day)
        }
    }

    @MainActor
    func submitFinalVerdict() async {
        guard !isEvaluating else { return }
        isEvaluating = true
        isTimerRunning = false
        sound.play(.submit)

        try? await Task.sleep(for: .milliseconds(600))

        let scenario = currentScenario
        var score = 0
        var notes: [String] = []

        if draft.stalkingDays == scenario.truthDays {
            score += 200
            let sortedDays = availableDays.filter { scenario.truthDays.contains($0) }.joined(separator: "、")
            notes.append("跟蹤日期正確（\(sortedDays)）：+200")
        } else {
            notes.append("跟蹤日期與監視器紀錄有出入")
        }

        if draft.escapeCarColor == scenario.truthCarColor {
            score += 200
            notes.append("逃逸車輛顏色正確（\(scenario.truthCarColor)）：+200")
        } else {
            notes.append("逃逸車輛顏色不符")
        }

        if draft.weaponCount == scenario.truthWeaponCount {
            score += 150
            notes.append("犯案工具數量正確（\(scenario.truthWeaponCount) 件）：+150")
        } else {
            notes.append("犯案工具數量與鑑識報告不符")
        }

        if draft.motiveOrMethod == scenario.truthMethod {
            score += 150
            notes.append("作案潛入手法推論正確：+150")
        } else {
            notes.append("作案潛入手法推論有誤")
        }

        let isSuspectCorrect = draft.suspectName == scenario.truthSuspect
        if isSuspectCorrect {
            score += 300
            notes.append("成功指認真兇（\(scenario.truthSuspect)）：+300")
        } else {
            notes.append("指認對象錯誤，真兇另有其人")
        }

        let timeBonus = remainingSeconds * 2
        score += timeBonus
        notes.append("剩餘時間獎勵（\(remainingSeconds) 秒）：+\(timeBonus)")

        let solved = isSuspectCorrect
            && draft.stalkingDays == scenario.truthDays
            && draft.escapeCarColor == scenario.truthCarColor
            && draft.weaponCount == scenario.truthWeaponCount
            && draft.motiveOrMethod == scenario.truthMethod

        if solved {
            sound.play(.success)
            var current = leaderboard
            current.append(
                LeaderboardEntry(
                    id: UUID(),
                    caseNumber: scenario.caseNumber,
                    suspect: draft.suspectName,
                    score: score,
                    remainingSeconds: remainingSeconds,
                    date: .now
                )
            )
            leaderboard = current
        } else {
            sound.play(.failure)
        }

        verdict = VerdictResult(isSolved: solved, score: score, feedbackItems: notes)
        isGameOver = true
        isEvaluating = false
        showVerdictCover = true
    }

    func replayGame(switchToNextCase: Bool = true) {
        if switchToNextCase {
            currentCaseIndex = (currentCaseIndex + 1) % scenarios.count
        }
        startNewInvestigation()
    }

    func returnToHome() {
        sound.play(.tap)
        isTimerRunning = false
        showVerdictCover = false
        currentScreen = .home
    }

    func updateDuration(_ seconds: Int) {
        totalDuration = seconds
        if !isTimerRunning {
            remainingSeconds = seconds
        }
    }
}

// MARK: - 4. 神秘偵探背景視圖

struct DetectiveBackgroundView: View {
    let theme: DetectiveTheme

    var body: some View {
        ZStack {
            switch theme {
            case .customImage:
                GeometryReader { proxy in
                    Image("detective_bg")
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                        .overlay(Color.black.opacity(0.48))
                }

            case .noirDesk:
                LinearGradient(
                    colors: [
                        Color(red: 0.06, green: 0.07, blue: 0.09),
                        Color(red: 0.11, green: 0.09, blue: 0.07),
                        Color(red: 0.04, green: 0.04, blue: 0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [
                        Color.detectiveGold.opacity(0.18),
                        Color.clear
                    ],
                    center: .top,
                    startRadius: 20,
                    endRadius: 520
                )

            case .evidenceBoard:
                LinearGradient(
                    colors: [
                        Color(red: 0.14, green: 0.09, blue: 0.06),
                        Color(red: 0.08, green: 0.05, blue: 0.04)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                RadialGradient(
                    colors: [
                        Color.red.opacity(0.14),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 40,
                    endRadius: 480
                )
            }

            Canvas { context, size in
                let step: CGFloat = 36
                var path = Path()
                for x in stride(from: 0, through: size.width, by: step) {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                }
                for y in stride(from: 0, through: size.height, by: step) {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                }
                context.stroke(path, with: .color(.white.opacity(0.03)), lineWidth: 0.5)
            }

            RadialGradient(
                colors: [.clear, .black.opacity(0.68)],
                center: .center,
                startRadius: 150,
                endRadius: 650
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - 5. 主視圖入口

struct ContentView: View {
    @State private var engine = DetectiveGameEngine()
    @State private var stampScale: CGFloat = 2.0

    var body: some View {
        @Bindable var bindableEngine = engine

        NavigationStack {
            ZStack {
                DetectiveBackgroundView(theme: engine.selectedTheme)

                Group {
                    switch engine.currentScreen {
                    case .home:
                        HomeLandingView()
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    case .investigation:
                        InvestigationStageView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    case .accusation:
                        FinalAccusationView()
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .animation(.easeInOut(duration: 0.28), value: engine.currentScreen)
            }
            .toolbar {
                #if os(macOS)
                ToolbarItem(placement: .navigation) {
                    if engine.currentScreen != .home {
                        Button {
                            if engine.currentScreen == .accusation {
                                engine.currentScreen = .investigation
                            } else {
                                engine.returnToHome()
                            }
                        } label: {
                            Label(
                                engine.currentScreen == .accusation ? "返回階段一・二" : "返回首頁",
                                systemImage: "chevron.left"
                            )
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    toolbarActionButtons
                }
                #else
                ToolbarItem(placement: .topBarLeading) {
                    if engine.currentScreen != .home {
                        Button {
                            engine.sound.play(.tap)
                            if engine.currentScreen == .accusation {
                                engine.currentScreen = .investigation
                            } else {
                                engine.returnToHome()
                            }
                        } label: {
                            Label(
                                engine.currentScreen == .accusation ? "返回重組" : "首頁",
                                systemImage: "chevron.left"
                            )
                        }
                    } else {
                        Button {
                            engine.activeSheet = .tutorial
                        } label: {
                            Label("教學", systemImage: "book.closed")
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    toolbarActionButtons
                }
                #endif
            }
            .sheet(item: $bindableEngine.activeSheet) { sheet in
                switch sheet {
                case .settings:
                    SettingsSheetView()
                case .tutorial:
                    TutorialSheetView()
                case .leaderboard:
                    LeaderboardSheetView()
                }
            }
            #if os(macOS)
            .sheet(isPresented: $bindableEngine.showVerdictCover) {
                VerdictCoverView(stampScale: $stampScale)
                    .padding()
                    .frame(minWidth: 500, minHeight: 460)
            }
            #else
            .fullScreenCover(isPresented: $bindableEngine.showVerdictCover) {
                VerdictCoverView(stampScale: $stampScale)
            }
            #endif
        }
        .preferredColorScheme(.dark)
        .environment(engine)
    }

    private var toolbarActionButtons: some View {
        HStack(spacing: 12) {
            // 快捷 BGM 靜音/播放切換鈕
            Button {
                engine.sound.isBgmEnabled.toggle()
            } label: {
                Image(systemName: engine.sound.isBgmEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .foregroundStyle(engine.sound.isBgmEnabled ? Color.detectiveGold : .secondary)
            }

            if engine.currentScreen != .home {
                Button {
                    engine.activeSheet = .tutorial
                } label: {
                    Image(systemName: "book.closed")
                }
            }
            Button {
                engine.activeSheet = .leaderboard
            } label: {
                Image(systemName: "trophy")
            }
            Button {
                engine.activeSheet = .settings
            } label: {
                Image(systemName: "gearshape")
            }
        }
    }
}

// MARK: - 6. 首頁視圖

struct HomeLandingView: View {
    @Environment(DetectiveGameEngine.self) private var engine

    var body: some View {
        let scenario = engine.currentScenario

        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "eye.trianglebadge.exclamationmark")
                        Text("SPECIAL INVESTIGATION BUREAU")
                    }
                    .font(.caption.monospaced().bold())
                    .foregroundStyle(Color.detectiveGold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.detectiveGold.opacity(0.14), in: Capsule())

                    Text("神秘案件：\n證物重組與推理檔案")
                        .font(.system(size: 30, weight: .black))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)

                    Text("共 \(engine.scenarios.count) 宗獨立懸案・點擊切換卷宗")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("待偵辦卷宗 // \(scenario.caseNumber)（\(engine.currentCaseIndex + 1)/\(engine.scenarios.count)）")
                            .font(.caption.monospaced().bold())
                            .foregroundStyle(Color.detectiveGold)
                        Spacer()
                        Button {
                            withAnimation(.snappy) {
                                engine.selectNextCase()
                            }
                        } label: {
                            Label("換一宗案件", systemImage: "arrow.triangle.2.circlepath")
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.detectiveGold.opacity(0.2), in: Capsule())
                                .foregroundStyle(Color.detectiveGold)
                        }
                        .buttonStyle(.plain)
                    }

                    HStack {
                        Text(scenario.title)
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Spacer()
                        Text("機密：\(scenario.securityLevel)")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.red.opacity(0.25), in: RoundedRectangle(cornerRadius: 4))
                            .foregroundStyle(.red)
                    }

                    Text(scenario.briefing)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.82))
                        .lineSpacing(4)

                    Divider()
                        .background(Color.detectiveBorder)

                    HStack {
                        Label("調查時限：\(engine.totalDuration / 60) 分鐘", systemImage: "timer")
                        Spacer()
                        Label("階段數：3 階段", systemImage: "list.number")
                    }
                    .font(.caption.bold())
                    .foregroundStyle(Color.detectiveGold)
                }
                .padding()
                .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 18))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.detectiveBorder, lineWidth: 1)
                )

                if let best = engine.leaderboard.first {
                    HStack {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(Color.detectiveGold)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("偵探社最高破案紀錄（\(best.caseNumber)）")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))
                            Text("\(best.score) 分（剩餘 \(best.remainingSeconds) 秒）")
                                .font(.subheadline.bold().monospacedDigit())
                                .foregroundStyle(Color.detectiveGold)
                        }
                        Spacer()
                        Button("查看榜單") {
                            engine.activeSheet = .leaderboard
                        }
                        .font(.caption.bold())
                        .foregroundStyle(Color.detectiveGold)
                    }
                    .padding()
                    .background(Color.detectivePaperLight, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.detectiveBorder, lineWidth: 1)
                    )
                }

                Button {
                    engine.startNewInvestigation()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass.circle.fill")
                            .font(.title3)
                        Text("開啟 \(scenario.caseNumber) 並開始調查")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.detectiveGold.gradient, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(.black)
                    .shadow(color: Color.detectiveGold.opacity(0.35), radius: 10, y: 4)
                }

                HStack(spacing: 12) {
                    Button {
                        engine.activeSheet = .tutorial
                    } label: {
                        Label("偵探指南", systemImage: "book.closed")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.detectiveBorder, lineWidth: 1))
                    }

                    Button {
                        engine.activeSheet = .settings
                    } label: {
                        Label("背景與音效", systemImage: "slider.horizontal.3")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.detectiveBorder, lineWidth: 1))
                    }
                }
                .foregroundStyle(.white)
            }
            .padding()
        }
        .navigationTitle("偵探事務所")
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

// MARK: - 7. 階段一 & 階段二頁面

struct InvestigationStageView: View {
    @Environment(DetectiveGameEngine.self) private var engine

    var body: some View {
        @Bindable var bindableEngine = engine

        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            ScrollView {
                VStack(spacing: 22) {
                    timerAndProgressHeader(now: context.date)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("階段一：現場線索與矛盾勘查", systemImage: "magnifyingglass")
                                .font(.title3.bold())
                                .foregroundStyle(Color.detectiveGold)
                            Spacer()
                            Text("已標記 \(engine.flaggedEvidenceIDs.count)/\(engine.evidences.count)")
                                .font(.caption.bold())
                                .foregroundStyle(.white.opacity(0.7))
                        }

                        Text("點擊可展開／收合詳細鑑識報告，點右上角星號可標記關鍵矛盾點。")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))

                        ForEach(engine.evidences) { item in
                            evidenceDetailCard(item)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Label("偵探隨手備忘錄（選填）", systemImage: "pencil.and.outline")
                                .font(.caption.bold())
                                .foregroundStyle(Color.detectiveGold)
                            TextField("記下你發現的時間矛盾或可疑細節...", text: $bindableEngine.draft.detectiveNote)
                                .textFieldStyle(.plain)
                                .padding(10)
                                .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
                                .foregroundStyle(.white)
                        }
                        .padding()
                        .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.detectiveBorder, lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Label("階段二：證物重組與案發還原", systemImage: "puzzlepiece.extension.fill")
                                .font(.title3.bold())
                                .foregroundStyle(Color.detectiveGold)
                            Spacer()
                            Text("完成 \(Int(engine.stageTwoProgress * 100))%")
                                .font(.caption.bold())
                                .foregroundStyle(Color.detectiveGold)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("1. 兇手跟蹤被害人的特定日期（可複選）")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                            HStack(spacing: 8) {
                                ForEach(engine.availableDays, id: \.self) { day in
                                    let selected = engine.draft.stalkingDays.contains(day)
                                    Button(day) {
                                        withAnimation(.snappy) {
                                            engine.toggleStalkingDay(day)
                                        }
                                    }
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(selected ? Color.detectiveGold : Color.detectiveChipBg, in: RoundedRectangle(cornerRadius: 10))
                                    .foregroundStyle(selected ? .black : .white)
                                }
                            }
                        }

                        Divider().background(Color.detectiveBorder)

                        HStack {
                            Text("2. 逃逸車輛顏色")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                            Spacer()
                            Picker("逃逸車輛顏色", selection: $bindableEngine.draft.escapeCarColor) {
                                ForEach(engine.carColors, id: \.self) { color in
                                    Text(color).tag(color)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(Color.detectiveGold)
                            .onChange(of: engine.draft.escapeCarColor) { _, _ in
                                engine.sound.play(.tap)
                            }
                        }

                        Divider().background(Color.detectiveBorder)

                        Stepper(value: $bindableEngine.draft.weaponCount, in: 0...10) {
                            HStack {
                                Text("3. 現場遺留工具數量")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(engine.draft.weaponCount) 件")
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(Color.detectiveGold)
                            }
                        }
                        .onChange(of: engine.draft.weaponCount) { _, _ in
                            engine.sound.play(.tap)
                        }

                        Divider().background(Color.detectiveBorder)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("4. 推論作案潛入手法")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                            Picker("作案潛入手法", selection: $bindableEngine.draft.motiveOrMethod) {
                                ForEach(engine.methods, id: \.self) { method in
                                    Text(method).tag(method)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(Color.detectiveGold)
                            .onChange(of: engine.draft.motiveOrMethod) { _, _ in
                                engine.sound.play(.tap)
                            }
                        }
                    }
                    .padding()
                    .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.detectiveBorder, lineWidth: 1))

                    Button {
                        engine.sound.play(.submit)
                        engine.currentScreen = .accusation
                    } label: {
                        HStack {
                            Text("前往階段三：嫌疑人比對與最終指認")
                                .font(.headline)
                            Image(systemName: "arrow.right.circle.fill")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.detectiveGold.gradient, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.black)
                    }
                }
                .padding()
            }
            .onChange(of: context.date) { _, newDate in
                engine.tick(now: newDate)
            }
        }
        .navigationTitle("\(engine.currentScenario.caseNumber)｜階段 1 & 2")
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func timerAndProgressHeader(now: Date) -> some View {
        let sec = max(0, Int(engine.deadline.timeIntervalSince(now).rounded(.down)))
        let isUrgent = sec <= 30

        return VStack(spacing: 8) {
            HStack {
                Label(
                    String(format: "剩餘時間 %02d:%02d", sec / 60, sec % 60),
                    systemImage: "timer"
                )
                .font(.headline.monospacedDigit())
                .foregroundStyle(isUrgent ? .red : Color.detectiveGold)
                .scaleEffect(isUrgent ? 1.05 : 1.0)
                .animation(.easeInOut(duration: 0.4).repeatForever(autoreverses: true), value: isUrgent)

                Spacer()

                Text("階段 1-2 進度 \(Int(engine.stageTwoProgress * 100))%")
                    .font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.8))
            }

            ProgressView(value: engine.stageTwoProgress)
                .tint(Color.detectiveGold)
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: engine.stageTwoProgress)
        }
        .padding()
        .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.detectiveBorder, lineWidth: 1))
    }

    private func evidenceDetailCard(_ item: CaseEvidence) -> some View {
        let isFlagged = engine.flaggedEvidenceIDs.contains(item.id)
        let isExpanded = engine.expandedEvidenceIDs.contains(item.id)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.code)
                    .font(.caption2.monospaced().bold())
                    .foregroundStyle(Color.detectiveGold)

                Text(item.category)
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.detectiveGold.opacity(0.2), in: Capsule())
                    .foregroundStyle(Color.detectiveGold)

                Spacer()

                Button {
                    withAnimation(.snappy) {
                        engine.toggleEvidenceFlag(item.id)
                    }
                } label: {
                    Image(systemName: isFlagged ? "star.fill" : "star")
                        .foregroundStyle(isFlagged ? .yellow : .white.opacity(0.5))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.snappy) {
                        engine.toggleEvidenceExpand(item.id)
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.6))
                }
                .buttonStyle(.plain)
            }

            Text(item.title)
                .font(.headline)
                .foregroundStyle(.white)

            Text(item.summary)
                .font(.caption)
                .foregroundStyle(Color.detectiveGold.opacity(0.9))

            if isExpanded {
                Text(item.detail)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.82))
                    .padding(.top, 4)
                    .lineSpacing(3)
            }
        }
        .padding()
        .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isFlagged ? Color.red.opacity(0.8) : Color.detectiveBorder, lineWidth: isFlagged ? 1.5 : 1)
        )
    }
}

// MARK: - 8. 階段三頁面

struct FinalAccusationView: View {
    @Environment(DetectiveGameEngine.self) private var engine

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            ScrollView {
                VStack(spacing: 20) {
                    let sec = max(0, Int(engine.deadline.timeIntervalSince(context.date).rounded(.down)))
                    HStack {
                        Label("階段三：最終審訊與指認", systemImage: "person.fill.questionmark")
                            .font(.headline)
                            .foregroundStyle(Color.detectiveGold)
                        Spacer()
                        Text(String(format: "%02d:%02d", sec / 60, sec % 60))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(sec <= 30 ? .red : Color.detectiveGold)
                    }
                    .padding()
                    .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.detectiveBorder, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("請點擊鎖定真兇嫌疑人")
                            .font(.title3.bold())
                            .foregroundStyle(Color.detectiveGold)

                        ForEach(engine.suspectProfiles) { suspect in
                            suspectCard(suspect)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("結案報告參數核對單", systemImage: "checklist")
                                .font(.headline)
                                .foregroundStyle(Color.detectiveGold)
                            Spacer()
                            Button("返回修改") {
                                engine.sound.play(.tap)
                                engine.currentScreen = .investigation
                            }
                            .font(.caption.bold())
                            .foregroundStyle(Color.detectiveGold)
                        }

                        Divider().background(Color.detectiveBorder)

                        summaryRow(
                            title: "跟蹤日期",
                            value: engine.draft.stalkingDays.isEmpty
                                ? "未填寫"
                                : engine.availableDays.filter { engine.draft.stalkingDays.contains($0) }.joined(separator: "、")
                        )
                        summaryRow(title: "逃逸車輛", value: engine.draft.escapeCarColor)
                        summaryRow(title: "犯案工具", value: "\(engine.draft.weaponCount) 件")
                        summaryRow(title: "潛入手法", value: engine.draft.motiveOrMethod)
                        summaryRow(
                            title: "指認對象",
                            value: engine.draft.suspectName.isEmpty ? "尚未選擇嫌疑人" : engine.draft.suspectName,
                            highlight: !engine.draft.suspectName.isEmpty
                        )

                        if !engine.draft.detectiveNote.isEmpty {
                            Text("隨手筆記：\(engine.draft.detectiveNote)")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.75))
                                .padding(.top, 4)
                        }
                    }
                    .padding()
                    .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.detectiveBorder, lineWidth: 1))

                    Button {
                        Task {
                            await engine.submitFinalVerdict()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if engine.isEvaluating {
                                ProgressView()
                                    .tint(.white)
                            }
                            Image(systemName: "seal.fill")
                            Text(engine.isEvaluating ? "機密檔案核對中..." : "指認兇手並蓋章結案")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            (engine.draft.suspectName.isEmpty ? Color.gray : Color(red: 0.75, green: 0.14, blue: 0.14)).gradient,
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.detectiveGold.opacity(0.6), lineWidth: 1)
                        )
                        .foregroundStyle(.white)
                    }
                    .disabled(engine.isEvaluating || engine.draft.suspectName.isEmpty)
                }
                .padding()
            }
            .onChange(of: context.date) { _, newDate in
                engine.tick(now: newDate)
            }
        }
        .navigationTitle("\(engine.currentScenario.caseNumber)｜階段 3")
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func suspectCard(_ suspect: SuspectProfile) -> some View {
        let isSelected = engine.draft.suspectName == suspect.name

        return Button {
            withAnimation(.snappy) {
                engine.sound.play(.tap)
                engine.draft.suspectName = suspect.name
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Image(systemName: suspect.avatarSymbol)
                        .font(.title2)
                        .frame(width: 42, height: 42)
                        .background(isSelected ? Color.red.opacity(0.3) : Color.detectiveChipBg, in: Circle())
                        .foregroundStyle(isSelected ? .red : Color.detectiveGold)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(suspect.name)
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(suspect.role)
                            .font(.caption)
                            .foregroundStyle(Color.detectiveGold)
                    }

                    Spacer()

                    if isSelected {
                        Text("已鎖定")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.red, in: Capsule())
                            .foregroundStyle(.white)
                    } else {
                        Image(systemName: "circle")
                            .foregroundStyle(.white.opacity(0.4))
                    }
                }

                Text("證詞：\(suspect.alibi)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))

                Text("比對備註：\(suspect.keyClueNote)")
                    .font(.caption)
                    .foregroundStyle(Color.detectiveGold.opacity(0.95))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(isSelected ? Color.red.opacity(0.14) : Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.red : Color.detectiveBorder, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func summaryRow(title: String, value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(highlight ? .red : Color.detectiveGold)
        }
    }
}

// MARK: - 9. 結案報告與 Sheet 彈窗視圖

struct VerdictCoverView: View {
    @Environment(DetectiveGameEngine.self) private var engine
    @Binding var stampScale: CGFloat

    var body: some View {
        ZStack {
            DetectiveBackgroundView(theme: engine.selectedTheme)

            VStack(spacing: 20) {
                Spacer()

                if let verdict = engine.verdict {
                    Text(engine.currentScenario.caseNumber)
                        .font(.caption.monospaced().bold())
                        .foregroundStyle(Color.detectiveGold)

                    Text(verdict.isSolved ? "案件偵破 // CASE CLOSED" : "結案失敗 // UNSOLVED")
                        .font(.system(size: 26, weight: .black, design: .monospaced))
                        .foregroundStyle(verdict.isSolved ? .green : .red)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(verdict.isSolved ? Color.green : Color.red, lineWidth: 4)
                        )
                        .rotationEffect(.degrees(-3))
                        .scaleEffect(stampScale)
                        .onAppear {
                            stampScale = 2.0
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
                                stampScale = 1.0
                            }
                        }

                    Text("最終得分：\(verdict.score)")
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(Color.detectiveGold)

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(verdict.feedbackItems, id: \.self) { line in
                            Text("• \(line)")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.92))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.detectiveBorder, lineWidth: 1))
                    .padding(.horizontal)
                }

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        engine.replayGame(switchToNextCase: true)
                    } label: {
                        Label("挑戰下一宗案件（Replay）", systemImage: "arrow.forward.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.detectiveGold, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.black)
                    }

                    Button {
                        engine.replayGame(switchToNextCase: false)
                    } label: {
                        Label("重玩本案（Retry）", systemImage: "arrow.counterclockwise")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.detectivePaperLight, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.detectiveBorder, lineWidth: 1))
                            .foregroundStyle(Color.detectiveGold)
                    }

                    Button {
                        engine.returnToHome()
                    } label: {
                        Label("返回偵探事務所首頁", systemImage: "house")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.detectivePaper, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.detectiveBorder, lineWidth: 1))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
        }
    }
}

struct SettingsSheetView: View {
    @Environment(DetectiveGameEngine.self) private var engine

    var body: some View {
        @Bindable var sound = engine.sound
        @Bindable var bindableEngine = engine

        NavigationStack {
            Form {
                Section("背景音樂（BGM）") {
                    Toggle("播放懸疑背景音樂", isOn: $sound.isBgmEnabled)
                    if sound.isBgmEnabled {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("BGM 音量")
                                Spacer()
                                Text("\(Int(sound.bgmVolume * 100))%")
                                    .foregroundStyle(.secondary)
                            }
                            Slider(value: $sound.bgmVolume, in: 0...1)
                        }
                    }
                }
                Section("操作音效") {
                    Toggle("啟用點擊與蓋章音效", isOn: $sound.isSoundEnabled)
                }
                Section("背景與視覺主題") {
                    Picker("卷宗背景風格", selection: $bindableEngine.selectedTheme) {
                        ForEach(DetectiveTheme.allCases) { theme in
                            Text(theme.rawValue).tag(theme)
                        }
                    }
                }
                Section("調查時間限制（下一局生效）") {
                    Picker("限時", selection: Binding(
                        get: { engine.totalDuration },
                        set: { engine.updateDuration($0) }
                    )) {
                        Text("3 分鐘（困難）").tag(180)
                        Text("4 分鐘（標準）").tag(240)
                        Text("5 分鐘（充裕）").tag(300)
                    }
                }
            }
            .navigationTitle("遊戲設定")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { engine.activeSheet = nil }
                }
            }
        }
    }
}

struct TutorialSheetView: View {
    @Environment(DetectiveGameEngine.self) private var engine

    var body: some View {
        NavigationStack {
            List {
                Section("首頁：選擇與接取機密卷宗") {
                    Text("支援多宗懸案切換，檢視案件背景與限時規則後啟動計時器。")
                }
                Section("階段一：現場勘查與標記矛盾") {
                    Text("閱讀監視器、鑑識報告與門禁紀錄，點擊星號標記關鍵證據，並可用備忘錄記下推論。")
                }
                Section("階段二：證物重組與案發還原") {
                    Text("還原兇手跟蹤日期、逃逸車輛顏色、工具數量與潛入手法，完成後前往階段三。")
                }
                Section("階段三：嫌疑人審訊與指認") {
                    Text("比對三位嫌疑人的不在場證明與證物矛盾，鎖定真兇並蓋章提交結案報告。")
                }
            }
            .navigationTitle("偵探辦案指南")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("了解") { engine.activeSheet = nil }
                }
            }
        }
    }
}

struct LeaderboardSheetView: View {
    @Environment(DetectiveGameEngine.self) private var engine

    var body: some View {
        NavigationStack {
            List {
                if engine.leaderboard.isEmpty {
                    ContentUnavailableView(
                        "尚無破案紀錄",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text("成功偵破案件後，成績將自動寫入排行榜。")
                    )
                } else {
                    ForEach(Array(engine.leaderboard.enumerated()), id: \.element.id) { index, entry in
                        HStack {
                            Text("#\(index + 1)")
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(Color.detectiveGold)
                            VStack(alignment: .leading) {
                                Text("\(entry.caseNumber)｜\(entry.suspect)")
                                    .font(.subheadline.bold())
                                Text("剩餘 \(entry.remainingSeconds) 秒 • \(entry.date.formatted(date: .abbreviated, time: .shortened))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(entry.score) 分")
                                .font(.headline.monospacedDigit())
                        }
                    }
                }
            }
            .navigationTitle("破案排行榜")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("關閉") { engine.activeSheet = nil }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}

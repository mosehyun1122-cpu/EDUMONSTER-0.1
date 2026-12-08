
import SwiftUI
import Combine

// MARK: - 저장 데이터

struct GameSave: Codable {

    var gold: Int
    var normalBalls: Int
    var superBalls: Int
    var hyperBalls: Int
    var ownedMonsters: [Monster]
    var needsNewStudy: Bool = false

    // 기존 저장 데이터 호환용
    var foodCount: Int = 0

    // 공용 간식 보유량
    var sharedFoodCounts: [String: Int] = [:]

    private enum CodingKeys: String, CodingKey {
        case gold
        case normalBalls
        case superBalls
        case hyperBalls
        case ownedMonsters
        case needsNewStudy
        case foodCount
        case sharedFoodCounts
    }

    init(
        gold: Int,
        normalBalls: Int,
        superBalls: Int,
        hyperBalls: Int,
        ownedMonsters: [Monster],
        needsNewStudy: Bool = false,
        foodCount: Int = 0,
        sharedFoodCounts: [String: Int] = [:]
    ) {
        self.gold = gold
        self.normalBalls = normalBalls
        self.superBalls = superBalls
        self.hyperBalls = hyperBalls
        self.ownedMonsters = ownedMonsters
        self.needsNewStudy = needsNewStudy
        self.foodCount = foodCount
        self.sharedFoodCounts = sharedFoodCounts
    }

    init(from decoder: Decoder) throws {

        let values = try decoder.container(keyedBy: CodingKeys.self)

        gold = try values.decode(Int.self, forKey: .gold)
        normalBalls = try values.decode(Int.self, forKey: .normalBalls)
        superBalls = try values.decode(Int.self, forKey: .superBalls)
        hyperBalls = try values.decode(Int.self, forKey: .hyperBalls)
        ownedMonsters = try values.decode([Monster].self, forKey: .ownedMonsters)

        needsNewStudy = try values.decodeIfPresent(
            Bool.self,
            forKey: .needsNewStudy
        ) ?? false

        foodCount = try values.decodeIfPresent(
            Int.self,
            forKey: .foodCount
        ) ?? 0

        sharedFoodCounts = try values.decodeIfPresent(
            [String: Int].self,
            forKey: .sharedFoodCounts
        ) ?? [:]
    }
}

// MARK: - 게임 저장소

@MainActor
final class GameStore: ObservableObject {

    @Published private(set) var gold = 500
    @Published private(set) var normalBalls = 5
    @Published private(set) var superBalls = 2
    @Published private(set) var hyperBalls = 0

    // 공용 간식 보유량
    @Published private(set) var sharedFoodCounts: [MonsterFood: Int] = [:]

    // 기존 foodCount를 참조하는 코드와의 호환
    var foodCount: Int {
        sharedFoodCount(.alphabetCookie)
    }

    @Published private(set) var ownedMonsters: [Monster] = []
    @Published private(set) var favoriteMonsterID: UUID? = nil

    @Published var encounter: Monster? = nil
    @Published var selectedBall: BallKind = .normal

    @Published private(set) var failedThrows = 0
    @Published private(set) var lastAccuracy = 0.0
    @Published private(set) var needsNewStudy = false

    @Published var activeStudyFileID: UUID? = nil
    @Published var selectedPart = 1
    @Published var showingPartMap = true
    @Published var activeStudyFileName = ""

    @Published private(set) var unlockedPart = 1
    @Published private(set) var caughtMonsterNeedsReview = false

    @Published var battleMessage = "몬스터볼을 선택하고 던져 보자!"

    private let saveKey = "EDUMONSTER_GAME_SAVE_V1"
    private let encounteredFilesKey = "EDUMONSTER_ENCOUNTERED_FILES_V1"

    private var encounteredFileIDs: Set<String> = []
    private var partProgressByFile: [String: Int] = [:]

    // MARK: 초기화

    init() {

        load()

        refreshDailySatiety()

        if favoriteMonsterID == nil,
           let first = ownedMonsters.first {

            favoriteMonsterID = first.id

            UserDefaults.standard.set(
                first.id.uuidString,
                forKey: "EDUMONSTER_FAVORITE_MONSTER_ID"
            )
        }
    }

    // MARK: 날짜 관리

    private func currentDateKey() -> String {

        let components = Calendar.current.dateComponents(
            [.year, .month, .day],
            from: Date()
        )

        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
    }

    // 날짜가 바뀌었으면 포만감 초기화
    func refreshDailySatiety() {

        let today = currentDateKey()
        var didChange = false

        for index in ownedMonsters.indices {

            if ownedMonsters[index].lastSatietyResetDate != today {

                ownedMonsters[index].satiety = 0
                ownedMonsters[index].lastSatietyResetDate = today

                didChange = true
            }
        }

        if didChange {
            save()
        }
    }

    // MARK: 대표 몬스터

    var favoriteMonster: Monster? {

        ownedMonsters.first(where: {
            $0.id == favoriteMonsterID
        }) ?? ownedMonsters.first
    }

    func setFavoriteMonster(_ monster: Monster) {

        guard ownedMonsters.contains(where: {
            $0.id == monster.id
        }) else {
            return
        }

        favoriteMonsterID = monster.id

        UserDefaults.standard.set(
            monster.id.uuidString,
            forKey: "EDUMONSTER_FAVORITE_MONSTER_ID"
        )
    }

    // MARK: 포획 확률

    var captureChance: Int {

        guard let monster = encounter else {
            return 0
        }

        if monster.studyFileID == CaptureTest.fileID {
            return 50
        }

        return min(
            95,
            max(
                5,
                Int(
                    (
                        monster.rarity.baseRate * lastAccuracy
                        + Double(selectedBall.bonus)
                    ).rounded()
                )
            )
        )
    }

    // MARK: 몬스터볼 개수

    func ballCount(_ ball: BallKind) -> Int {

        switch ball {
        case .normal:
            return normalBalls
        case .superBall:
            return superBalls
        case .hyper:
            return hyperBalls
        }
    }

    // MARK: 공용 간식 개수

    func sharedFoodCount(_ food: MonsterFood) -> Int {
        sharedFoodCounts[food, default: 0]
    }

    // MARK: 문제 보상 및 경험치

    func rewardForAnswer(
        isCorrect: Bool,
        forMonsterID monsterID: UUID? = nil
    ) {

        let base = isCorrect ? 10 : 2

        let companionBonus = ownedMonsters.reduce(0) {
            $0 + $1.bonusGold
        }

        gold += base + companionBonus

        if isCorrect {

            if let monsterID,
               let index = ownedMonsters.firstIndex(where: {
                   $0.id == monsterID
               }) {

                // 해당 몬스터에게 전용 간식 지급
                ownedMonsters[index].exclusiveSnackCount += 1

                // 해당 몬스터에게 경험치 지급
                let levelUps = ownedMonsters[index].addExperience(10)

                if levelUps > 0 {
                    battleMessage =
                        "\(ownedMonsters[index].name)이(가) 레벨 \(ownedMonsters[index].level)(으)로 성장했어!"
                }

            } else {

                // 기존 일반 문제 보상은 공용 알파벳 쿠키로 지급
                sharedFoodCounts[.alphabetCookie, default: 0] += 1
            }
        }

        save()
    }

    // MARK: 공용 간식 구매

    func buyFood(_ food: MonsterFood) {

        guard gold >= food.price else {

            battleMessage = "골드가 부족해! 문제를 더 풀어보자."
            return
        }

        gold -= food.price

        sharedFoodCounts[food, default: 0] += 1

        battleMessage = "\(food.title)을(를) 구매했어!"

        save()
    }

    // 기존 buyFood() 호출 코드와의 호환
    func buyFood() {
        buyFood(.alphabetCookie)
    }

    // MARK: 공용 간식 먹이기

    @discardableResult
    func feedMonster(
        _ monsterID: UUID,
        food: MonsterFood
    ) -> Bool {

        refreshDailySatiety()

        guard let index = ownedMonsters.firstIndex(where: {
            $0.id == monsterID
        }) else {

            battleMessage = "몬스터를 찾을 수 없어."
            return false
        }

        guard ownedMonsters[index].satiety < 100 else {

            battleMessage = "이 몬스터는 이미 포만감이 가득해!"
            return false
        }

        guard sharedFoodCount(food) > 0 else {

            battleMessage = "\(food.title)이(가) 부족해! 타운에서 구매해 줘."
            return false
        }

        sharedFoodCounts[food, default: 0] -= 1

        increaseSatiety(
            for: index,
            amount: food.satietyValue,
            foodName: food.title
        )

        return true
    }

    // 기존 feedMonster(_:) 호출 코드와의 호환
    @discardableResult
    func feedMonster(_ monsterID: UUID) -> Bool {
        feedMonster(monsterID, food: .alphabetCookie)
    }

    // MARK: 몬스터 전용 간식 먹이기

    @discardableResult
    func feedMonsterWithExclusiveSnack(
        _ monsterID: UUID
    ) -> Bool {

        refreshDailySatiety()

        guard let index = ownedMonsters.firstIndex(where: {
            $0.id == monsterID
        }) else {

            battleMessage = "몬스터를 찾을 수 없어."
            return false
        }

        guard ownedMonsters[index].satiety < 100 else {

            battleMessage = "이 몬스터는 이미 포만감이 가득해!"
            return false
        }

        guard ownedMonsters[index].exclusiveSnackCount > 0 else {

            battleMessage = "전용 간식이 부족해! 이 몬스터로 복습하면 간식을 얻을 수 있어."
            return false
        }

        ownedMonsters[index].exclusiveSnackCount -= 1

        increaseSatiety(
            for: index,
            amount: 5,
            foodName: "전용 간식"
        )

        return true
    }

    // MARK: 포만감 증가 및 보상

    private func increaseSatiety(
        for index: Int,
        amount: Int,
        foodName: String
    ) {

        let today = currentDateKey()

        let oldSatiety = ownedMonsters[index].satiety

        ownedMonsters[index].satiety = min(
            100,
            oldSatiety + amount
        )

        let newSatiety = ownedMonsters[index].satiety

        if newSatiety >= 100,
           ownedMonsters[index].lastSatietyRewardDate != today {

            let levelUps = ownedMonsters[index].addExperience(50)

            ownedMonsters[index].lastSatietyRewardDate = today

            if levelUps > 0 {

                battleMessage =
                    "\(foodName)을(를) 먹었어! 포만감 100 달성! EXP +50, 레벨업!"

            } else {

                battleMessage =
                    "\(foodName)을(를) 먹었어! 포만감 100 달성! 보너스 EXP +50!"
            }

        } else {

            battleMessage =
                "\(foodName)을(를) 먹었어! 포만감 \(oldSatiety) → \(newSatiety)"
        }

        save()
    }

    // MARK: 플레이어 레벨

    var playerLevel: Int {

        max(
            1,
            1 + ownedMonsters.reduce(0) {
                $0 + max(0, $1.level - 1)
            } / 5
        )
    }

    // MARK: 학습 자료 선택

    func setActiveStudyFile(_ id: UUID) {

        activeStudyFileID = id

        let key = id.uuidString

        unlockedPart = max(
            1,
            min(11, partProgressByFile[key] ?? 1)
        )

        selectedPart = unlockedPart
    }

    func selectPart(_ part: Int) {

        guard (1...11).contains(part),
              part <= unlockedPart else {
            return
        }

        selectedPart = part
        showingPartMap = false
    }

    // MARK: 포획 테스트

    func startCaptureTest() {

        ownedMonsters.removeAll {
            $0.studyFileID == CaptureTest.fileID
        }

        if let favoriteMonsterID,
           !ownedMonsters.contains(where: { $0.id == favoriteMonsterID }) {

            self.favoriteMonsterID = ownedMonsters.first?.id

            if let id = self.favoriteMonsterID {
                UserDefaults.standard.set(
                    id.uuidString,
                    forKey: "EDUMONSTER_FAVORITE_MONSTER_ID"
                )
            } else {
                UserDefaults.standard.removeObject(
                    forKey: "EDUMONSTER_FAVORITE_MONSTER_ID"
                )
            }
        }

        activeStudyFileID = CaptureTest.fileID
        activeStudyFileName = CaptureTest.displayName

        selectedPart = 1
        unlockedPart = 1
        showingPartMap = true

        caughtMonsterNeedsReview = false
        needsNewStudy = false
        failedThrows = 0
        selectedBall = .normal

        if normalBalls == 0 {
            normalBalls = 5
        }

        encounter = monsterPreview(for: CaptureTest.fileID)

        battleMessage = "테스트 포획이야. 포획 확률은 50%야."

        save()
    }

    func openStudyFile(_ file: StudyFile) {

        activeStudyFileID = file.id
        activeStudyFileName = file.name

        let key = file.id.uuidString

        unlockedPart = max(
            1,
            min(11, partProgressByFile[key] ?? 1)
        )

        selectedPart = 1
        showingPartMap = true

        caughtMonsterNeedsReview = ownedMonsters.contains {
            $0.studyFileID == file.id
        }

        encounter = nil
        needsNewStudy = false
    }

    // MARK: 포획 여부

    func isCaught(fileID: UUID) -> Bool {

        ownedMonsters.contains {
            $0.studyFileID == fileID
        }
    }

    // MARK: 학습 진행도

    func progress(for fileID: UUID) -> Int {

        min(
            100,
            ((partProgressByFile[fileID.uuidString] ?? 1) - 1) * 20
        )
    }

    // MARK: PDF별 몬스터 미리보기

    func monsterPreview(for fileID: UUID) -> Monster {

        let value = fileID.uuidString.unicodeScalars.reduce(0) {
            $0 + Int($1.value)
        }

        let pool: [Monster] = [

            Monster(
                name: "호기심 슬라임",
                emoji: "💧",
                rarity: .common
            ),

            Monster(
                name: "탐구 개구리",
                emoji: "🐸",
                rarity: .rare
            ),

            Monster(
                name: "지식 돌고래",
                emoji: "🐬",
                rarity: .epic
            ),

            Monster(
                name: "기억 슬라임",
                emoji: "🟢",
                rarity: .common
            ),

            Monster(
                name: "집중 토끼",
                emoji: "🐰",
                rarity: .rare
            ),

            Monster(
                name: "사고 사슴",
                emoji: "🦌",
                rarity: .epic
            ),

            Monster(
                name: "창의 여우",
                emoji: "🦊",
                rarity: .rare
            ),

            Monster(
                name: "도전 도마뱀",
                emoji: "🦎",
                rarity: .common
            ),

            Monster(
                name: "지혜 드래곤",
                emoji: "🐉",
                rarity: .legendary
            )
        ]

        let monsterIndex = (value / 3) % pool.count

        var monster = pool[monsterIndex]

        monster.studyFileID = fileID

        return monster
    }

    // MARK: 다음 파트 잠금 해제

    func unlockNextPart() {

        unlockedPart = min(
            11,
            max(unlockedPart, selectedPart + 1)
        )

        if let fileID = activeStudyFileID {

            partProgressByFile[fileID.uuidString] = unlockedPart

            UserDefaults.standard.set(
                partProgressByFile,
                forKey: "EDUMONSTER_PART_PROGRESS_BY_FILE"
            )
        }
    }

    // MARK: 탐험 완료

    func finishStudySession(correct: Int, total: Int) {

        lastAccuracy = total > 0
            ? Double(correct) / Double(total)
            : 0

        needsNewStudy = false

        if let fileID = activeStudyFileID {

            partProgressByFile[fileID.uuidString] = 6

            UserDefaults.standard.set(
                partProgressByFile,
                forKey: "EDUMONSTER_PART_PROGRESS_BY_FILE"
            )
        }

        save()
    }

    // MARK: 몬스터 출현

    func createEncounter(accuracy: Double) {

        guard !needsNewStudy,
              encounter == nil else {
            return
        }

        guard let fileID = activeStudyFileID else {

            battleMessage = "먼저 탐험할 PDF 자료를 선택해 줘!"
            return
        }

        guard !ownedMonsters.contains(where: {
            $0.studyFileID == fileID
        }) else {

            battleMessage = "이 자료의 몬스터는 이미 동료가 되었어! 복습 훈련을 진행해 줘!"

            caughtMonsterNeedsReview = true

            return
        }

        let fileKey = fileID.uuidString

        encounteredFileIDs.insert(fileKey)

        UserDefaults.standard.set(
            Array(encounteredFileIDs),
            forKey: encounteredFilesKey
        )

        lastAccuracy = accuracy
        failedThrows = 0

        let selected = monsterPreview(for: fileID)

        encounter = selected

        selectedBall = .normal

        battleMessage = "야생 몬스터가 나타났어! 포획을 시도해 보자."
    }

    // MARK: 몬스터볼 구매

    func buyBall(_ ball: BallKind) {

        guard gold >= ball.price else {

            battleMessage = "골드가 부족해! 문제를 더 풀어보자."
            return
        }

        gold -= ball.price

        addBall(ball, amount: 1)

        battleMessage = "\(ball.title)을(를) 구매했어!"

        save()
    }

    // MARK: 몬스터 포획

    enum ThrowOutcome {
        case caught(Monster)
        case missed
        case escaped
        case unavailable
    }

    @discardableResult
    func throwBall() -> ThrowOutcome {

        guard encounter != nil else {
            return .unavailable
        }

        guard ballCount(selectedBall) > 0 else {

            battleMessage = "해당 몬스터볼이 부족해. 타운에서 구매해 줘!"
            return .unavailable
        }

        addBall(selectedBall, amount: -1)

        let success = Double.random(in: 0..<100)
            < Double(captureChance)

        let outcome: ThrowOutcome

        if success, var caught = encounter {

            // 새로 포획한 몬스터에게 전용 간식 5개 지급
            caught.exclusiveSnackCount = 5

            // 새 몬스터의 포만감 초기화
            caught.satiety = 0
            caught.lastSatietyResetDate = currentDateKey()
            caught.lastSatietyRewardDate = nil

            ownedMonsters.append(caught)

            caughtMonsterNeedsReview = true

            encounter = nil

            battleMessage = "포획 성공! \(caught.name)이(가) 동료가 되었어! 전용 간식 5개와 보상 100G 획득!"

            gold += 100

            outcome = .caught(caught)

        } else {

            failedThrows += 1

            if failedThrows >= 3 {

                let escapedName = encounter?.name ?? "몬스터"

                encounter = nil

                needsNewStudy = true

                battleMessage = "아쉽게도 \(escapedName)이(가) 도망갔어. 다시 만나려면 새로운 문제 탐험을 완료해야 해!"

                outcome = .escaped

            } else {

                battleMessage = "포획 실패! 몬스터가 버티고 있어. 다시 도전해 보자!"

                outcome = .missed
            }
        }

        save()

        return outcome
    }

    // MARK: 포획 후 복습 완료

    func completeMonsterReview() {

        caughtMonsterNeedsReview = false

        save()
    }

    // MARK: 전투 메시지 초기화

    func clearBattleMessage() {

        battleMessage = "새로운 탐험을 시작해 보자!"
    }

    // MARK: 학습 자료 삭제

    func deleteStudyFile(fileID: UUID) {

        let id = fileID.uuidString

        UserDefaults.standard.removeObject(
            forKey: "EDUMONSTER_AI_PARTS_\(id)"
        )

        UserDefaults.standard.removeObject(
            forKey: "EDUMONSTER_WRONG_\(id)"
        )

        partProgressByFile.removeValue(forKey: id)

        UserDefaults.standard.set(
            partProgressByFile,
            forKey: "EDUMONSTER_PART_PROGRESS_BY_FILE"
        )

        encounteredFileIDs.remove(id)

        UserDefaults.standard.set(
            Array(encounteredFileIDs),
            forKey: encounteredFilesKey
        )

        if activeStudyFileID == fileID {

            activeStudyFileID = nil
            activeStudyFileName = ""

            selectedPart = 1
            unlockedPart = 1

            showingPartMap = true
            encounter = nil
            caughtMonsterNeedsReview = false
            needsNewStudy = false

            failedThrows = 0
            lastAccuracy = 0
        }

        save()
    }

    // MARK: 몬스터볼 개수 변경

    private func addBall(_ ball: BallKind, amount: Int) {

        switch ball {

        case .normal:
            normalBalls = max(0, normalBalls + amount)

        case .superBall:
            superBalls = max(0, superBalls + amount)

        case .hyper:
            hyperBalls = max(0, hyperBalls + amount)
        }
    }

    // MARK: 저장

    private func save() {

        var savedFoodCounts: [String: Int] = [:]

        for food in MonsterFood.allCases {
            savedFoodCounts[food.rawValue] = sharedFoodCount(food)
        }

        let data = GameSave(
            gold: gold,
            normalBalls: normalBalls,
            superBalls: superBalls,
            hyperBalls: hyperBalls,
            ownedMonsters: ownedMonsters,
            needsNewStudy: needsNewStudy,
            foodCount: foodCount,
            sharedFoodCounts: savedFoodCounts
        )

        if let encoded = try? JSONEncoder().encode(data) {

            UserDefaults.standard.set(
                encoded,
                forKey: saveKey
            )
        }
    }

    // MARK: 불러오기

    private func load() {

        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let saved = try? JSONDecoder().decode(
                GameSave.self,
                from: data
              ) else {
            return
        }

        gold = saved.gold
        normalBalls = saved.normalBalls
        superBalls = saved.superBalls
        hyperBalls = saved.hyperBalls

        ownedMonsters = saved.ownedMonsters

        // 새 공용 간식 데이터 불러오기
        for food in MonsterFood.allCases {

            sharedFoodCounts[food] = max(
                0,
                saved.sharedFoodCounts[food.rawValue] ?? 0
            )
        }

        // 이전 버전의 foodCount를 알파벳 쿠키로 이전
        if saved.sharedFoodCounts[MonsterFood.alphabetCookie.rawValue] == nil {

            sharedFoodCounts[.alphabetCookie] = max(
                0,
                saved.foodCount
            )
        }

        if let savedFavoriteID = UserDefaults.standard.string(
            forKey: "EDUMONSTER_FAVORITE_MONSTER_ID"
        ) {

            favoriteMonsterID = UUID(uuidString: savedFavoriteID)
        }

        needsNewStudy = saved.needsNewStudy

        encounteredFileIDs = Set(
            UserDefaults.standard.stringArray(
                forKey: encounteredFilesKey
            ) ?? []
        )

        partProgressByFile = UserDefaults.standard.dictionary(
            forKey: "EDUMONSTER_PART_PROGRESS_BY_FILE"
        ) as? [String: Int] ?? [:]

        if let fileID = activeStudyFileID {

            unlockedPart = max(
                1,
                min(11, partProgressByFile[fileID.uuidString] ?? 1)
            )
        }
    }
}

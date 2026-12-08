
import SwiftUI

// MARK: - 몬스터 등급

enum MonsterRarity: String, Codable {

    case common
    case rare
    case epic
    case legendary

    var title: String {
        switch self {
        case .common: return "일반"
        case .rare: return "희귀"
        case .epic: return "에픽"
        case .legendary: return "전설"
        }
    }

    var baseRate: Double {
        switch self {
        case .common: return 90
        case .rare: return 80
        case .epic: return 65
        case .legendary: return 50
        }
    }

    var bonusGold: Int {
        switch self {
        case .common: return 1
        case .rare: return 2
        case .epic: return 3
        case .legendary: return 5
        }
    }
}

// MARK: - 몬스터

struct Monster: Identifiable, Codable {

    var id: UUID
    var name: String
    var emoji: String
    var rarity: MonsterRarity
    var level: Int
    var exp: Int
    var studyFileID: UUID?

    // 몬스터 전용 간식 보유량
    var exclusiveSnackCount: Int

    // 포만감 (0~100)
    var satiety: Int

    // 마지막 포만감 초기화 날짜
    var lastSatietyResetDate: String?

    // 마지막 포만감 보상 수령 날짜
    var lastSatietyRewardDate: String?

    var bonusGold: Int {
        rarity.bonusGold
    }

    // 다음 레벨까지 필요한 경험치
    var requiredExp: Int {
        level * 100
    }

    // 경험치 진행률
    var expProgress: Double {
        min(1.0, Double(exp) / Double(max(requiredExp, 1)))
    }

    init(
        id: UUID = UUID(),
        name: String,
        emoji: String,
        rarity: MonsterRarity,
        level: Int = 1,
        exp: Int = 0,
        studyFileID: UUID? = nil,
        exclusiveSnackCount: Int = 0,
        satiety: Int = 0,
        lastSatietyResetDate: String? = nil,
        lastSatietyRewardDate: String? = nil
    ) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.rarity = rarity
        self.level = level
        self.exp = exp
        self.studyFileID = studyFileID
        self.exclusiveSnackCount = exclusiveSnackCount
        self.satiety = min(100, max(0, satiety))
        self.lastSatietyResetDate = lastSatietyResetDate
        self.lastSatietyRewardDate = lastSatietyRewardDate
    }

    // 경험치 획득 및 레벨업
    mutating func addExperience(_ amount: Int) -> Int {

        guard amount > 0 else {
            return 0
        }

        exp += amount

        var levelUps = 0

        while exp >= requiredExp {
            exp -= requiredExp
            level += 1
            levelUps += 1
        }

        return levelUps
    }

    // 기존 저장 데이터 호환
    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case emoji
        case rarity
        case level
        case exp
        case studyFileID
        case exclusiveSnackCount
        case satiety
        case lastSatietyResetDate
        case lastSatietyRewardDate
    }

    init(from decoder: Decoder) throws {

        let values = try decoder.container(keyedBy: CodingKeys.self)

        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try values.decode(String.self, forKey: .name)
        emoji = try values.decode(String.self, forKey: .emoji)
        rarity = try values.decode(MonsterRarity.self, forKey: .rarity)

        level = try values.decodeIfPresent(Int.self, forKey: .level) ?? 1
        exp = try values.decodeIfPresent(Int.self, forKey: .exp) ?? 0

        studyFileID = try values.decodeIfPresent(
            UUID.self,
            forKey: .studyFileID
        )

        exclusiveSnackCount = max(
            0,
            try values.decodeIfPresent(
                Int.self,
                forKey: .exclusiveSnackCount
            ) ?? 0
        )

        satiety = min(
            100,
            max(
                0,
                try values.decodeIfPresent(
                    Int.self,
                    forKey: .satiety
                ) ?? 0
            )
        )

        lastSatietyResetDate = try values.decodeIfPresent(
            String.self,
            forKey: .lastSatietyResetDate
        )

        lastSatietyRewardDate = try values.decodeIfPresent(
            String.self,
            forKey: .lastSatietyRewardDate
        )
    }
}

// MARK: - 몬스터볼

enum BallKind: String, CaseIterable, Identifiable {

    case normal
    case superBall
    case hyper

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .normal: return "일반 몬스터볼"
        case .superBall: return "슈퍼 몬스터볼"
        case .hyper: return "하이퍼 몬스터볼"
        }
    }

    var emoji: String {
        switch self {
        case .normal: return "🔴"
        case .superBall: return "🔵"
        case .hyper: return "🟣"
        }
    }

    var price: Int {
        switch self {
        case .normal: return 100
        case .superBall: return 250
        case .hyper: return 500
        }
    }

    var bonus: Int {
        switch self {
        case .normal: return 0
        case .superBall: return 10
        case .hyper: return 20
        }
    }
}

// MARK: - 공용 간식

enum MonsterFood: String, CaseIterable, Identifiable, Codable {

    case alphabetCookie
    case knowledgeJelly
    case formulaSandwich
    case wisdomCake

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .alphabetCookie: return "알파벳 쿠키"
        case .knowledgeJelly: return "지식 젤리"
        case .formulaSandwich: return "공식 샌드위치"
        case .wisdomCake: return "지혜의 케이크"
        }
    }

    var emoji: String {
        switch self {
        case .alphabetCookie: return "🍪"
        case .knowledgeJelly: return "🍬"
        case .formulaSandwich: return "🥪"
        case .wisdomCake: return "🎂"
        }
    }

    var price: Int {
        switch self {
        case .alphabetCookie: return 10
        case .knowledgeJelly: return 20
        case .formulaSandwich: return 35
        case .wisdomCake: return 65
        }
    }

    var satietyValue: Int {
        switch self {
        case .alphabetCookie: return 15
        case .knowledgeJelly: return 30
        case .formulaSandwich: return 50
        case .wisdomCake: return 100
        }
    }

    // 기존 코드에서 MonsterFood.snack을 사용하던 경우를 위한 호환
    static var snack: MonsterFood {
        .alphabetCookie
    }
}

// MARK: - 문제 데이터

struct DemoQuestion: Codable {

    let prompt: String
    let choices: [String]
    let answerIndex: Int
    var explanation: String = ""

    static let samples = [

        DemoQuestion(
            prompt: "컴퓨터의 중앙처리장치(CPU)가 수행하는 주요 역할은?",
            choices: ["데이터 저장", "명령어 처리", "화면 출력", "전원 공급"],
            answerIndex: 1
        ),

        DemoQuestion(
            prompt: "SwiftUI에서 화면의 기본 구성 단위로 사용하는 것은?",
            choices: ["View", "Activity", "Fragment", "Widget만"],
            answerIndex: 0
        ),

        DemoQuestion(
            prompt: "변수의 값을 변경할 수 없도록 선언하는 키워드는?",
            choices: ["var", "let", "func", "class"],
            answerIndex: 1
        ),

        DemoQuestion(
            prompt: "배열의 여러 요소를 순서대로 반복할 때 사용하는 구문은?",
            choices: ["if", "switch", "for-in", "guard"],
            answerIndex: 2
        ),

        DemoQuestion(
            prompt: "앱의 데이터를 기기에 저장할 때 사용할 수 있는 간단한 저장소는?",
            choices: ["UserDefaults", "ProgressView", "NavigationStack", "Button"],
            answerIndex: 0
        ),

        DemoQuestion(
            prompt: "Swift에서 함수를 선언할 때 사용하는 키워드는?",
            choices: ["var", "func", "let", "import"],
            answerIndex: 1
        ),

        DemoQuestion(
            prompt: "조건에 따라 실행 흐름을 나눌 때 사용하는 구문은?",
            choices: ["if", "struct", "import", "return만"],
            answerIndex: 0
        ),

        DemoQuestion(
            prompt: "SwiftUI에서 세로 방향으로 뷰를 배치하는 컨테이너는?",
            choices: ["HStack", "ZStack", "VStack", "List만"],
            answerIndex: 2
        ),

        DemoQuestion(
            prompt: "반복해서 실행할 코드를 작성할 때 사용할 수 있는 구문은?",
            choices: ["for-in", "struct", "import", "enum만"],
            answerIndex: 0
        ),

        DemoQuestion(
            prompt: "화면을 구성하는 텍스트를 표시하는 SwiftUI 뷰는?",
            choices: ["Text", "ImagePicker", "Bundle", "URLSession만"],
            answerIndex: 0
        )
    ]
}

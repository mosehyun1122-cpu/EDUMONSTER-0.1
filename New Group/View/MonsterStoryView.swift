
import SwiftUI

struct MonsterStoryView: View {

    let monster: Monster

    @Environment(\.dismiss) private var dismiss

    var body: some View {

        ZStack {

            Color(
                red: 0.965,
                green: 0.957,
                blue: 0.992
            )
            .ignoresSafeArea()

            ScrollView {

                VStack(spacing: 22) {

                    // 상단 몬스터 이미지
                    VStack(spacing: 12) {

                        Text(monster.emoji)
                            .font(.system(size: 100))

                        Text(monster.name)
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("\(monster.rarity.title) 몬스터의 이야기")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 24))

                    // 챕터 정보
                    VStack(alignment: .leading, spacing: 12) {

                        Text("CHAPTER 01")
                            .font(.caption)
                            .fontWeight(.bold)
                            .tracking(2)
                            .foregroundStyle(
                                Color(red: 0.43, green: 0.52, blue: 0.83)
                            )

                        Text("처음 만난 날")
                            .font(.title2)
                            .fontWeight(.bold)

                        Divider()

                        // 추후 몬스터별 실제 스토리로 교체할 영역
                        Text(
                            "\(monster.name)의 이야기가 시작되는 곳이야."
                        )
                        .font(.body)
                        .lineSpacing(8)

                        Text(
                            "아직 이 몬스터의 이야기는 준비 중이야. 앞으로 이곳에 몬스터만의 특별한 과거와 모험, 그리고 너와 함께하는 이야기가 기록될 거야."
                        )
                        .font(.body)
                        .lineSpacing(8)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 24))

                    // 하단 안내
                    HStack(spacing: 8) {

                        Image(systemName: "book.closed.fill")

                        Text("다음 이야기를 기대해 줘!")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 12)
                }
                .padding()
            }
        }
        .navigationTitle("몬스터 이야기")
        .navigationBarTitleDisplayMode(.inline)
    }
}

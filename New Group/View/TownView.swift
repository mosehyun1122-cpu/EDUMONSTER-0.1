
import SwiftUI

struct TownView: View {

    @EnvironmentObject private var game: GameStore

    @State private var selectedCategory: ShopCategory = .balls

    private enum ShopCategory {
        case balls
        case food
    }

    var body: some View {

        NavigationStack {

            VStack(spacing: 12) {

                // MARK: 상단 제목 및 골드

                HStack(alignment: .center) {

                    VStack(alignment: .leading, spacing: 3) {

                        Text("🏡 모험가의 마을")
                            .font(.title2.bold())

                        Text("모험에 필요한 물품을 준비하자!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    HStack(spacing: 4) {

                        Text("🪙")
                        Text("\(game.gold)G")
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.white)
                    .clipShape(Capsule())
                }
                .padding(.top, 8)

                // MARK: 카테고리 선택

                HStack(spacing: 8) {

                    categoryButton(
                        title: "몬스터볼",
                        emoji: "🔴",
                        category: .balls
                    )

                    categoryButton(
                        title: "간식",
                        emoji: "🍪",
                        category: .food
                    )
                }

                // MARK: 상품 목록

                if selectedCategory == .balls {
                    ballShop
                } else {
                    foodShop
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .background(AppTheme.background)
            .navigationTitle("타운 상점")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - 카테고리 버튼

    private func categoryButton(
        title: String,
        emoji: String,
        category: ShopCategory
    ) -> some View {

        let isSelected = selectedCategory == category

        return Button {

            withAnimation(.easeInOut(duration: 0.18)) {
                selectedCategory = category
            }

        } label: {

            HStack(spacing: 7) {

                Text(emoji)
                    .font(.system(size: 17))

                Text(title)
                    .font(.subheadline.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                isSelected
                ? AppTheme.primary.opacity(0.13)
                : Color.white
            )
            .foregroundStyle(
                isSelected
                ? AppTheme.primary
                : Color.primary
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {

                RoundedRectangle(cornerRadius: 12)
                    .stroke(
                        isSelected
                        ? AppTheme.primary
                        : Color.gray.opacity(0.15),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 몬스터볼 상점

    private var ballShop: some View {

        VStack(alignment: .leading, spacing: 13) {

            Text("몬스터볼")
                .font(.headline)

            ForEach(BallKind.allCases) { ball in

                HStack(spacing: 10) {

                    Text(ball.emoji)
                        .font(.system(size: 40))
                        .frame(width: 50)

                    VStack(alignment: .leading, spacing: 5) {

                        Text(ball.title)
                            .font(.headline)

                        Text(
                            "포획확률 +\(ball.bonus)% · 보유 \(game.ballCount(ball))개"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 4)

                    purchaseButton(
                        price: ball.price,
                        action: {
                            game.buyBall(ball)
                        }
                    )
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 17)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 13))
            }
        }
        .padding(.top, 2)
    }

    // MARK: - 공용 간식 상점

    private var foodShop: some View {

        VStack(alignment: .leading, spacing: 13) {

            HStack {

                Text("공용 간식")
                    .font(.headline)

                Spacer()

                Text("모든 몬스터 사용 가능")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(MonsterFood.allCases) { food in

                HStack(spacing: 10) {

                    Text(food.emoji)
                        .font(.system(size: 40))
                        .frame(width: 50)

                    VStack(alignment: .leading, spacing: 5) {

                        Text(food.title)
                            .font(.headline)

                        Text(
                            "포만감 +\(food.satietyValue) · 보유 \(game.sharedFoodCount(food))개"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 4)

                    purchaseButton(
                        price: food.price,
                        action: {
                            game.buyFood(food)
                        }
                    )
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 17)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 13))
            }
        }
        .padding(.top, 2)
    }

    // MARK: - 구매 버튼

    private func purchaseButton(
        price: Int,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            Text("\(price)G")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    game.gold >= price
                    ? AppTheme.primary
                    : Color.gray
                )
                .clipShape(RoundedRectangle(cornerRadius: 9))
        }
        .disabled(game.gold < price)
    }
}

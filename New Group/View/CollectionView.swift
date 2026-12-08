
import SwiftUI

struct CollectionView: View {

    @EnvironmentObject private var game: GameStore

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(alignment: .leading, spacing: 14) {

                    Text("모험에서 만난 몬스터들을 확인해 보자!")
                        .foregroundStyle(.secondary)

                    if game.ownedMonsters.isEmpty {

                        VStack(spacing: 10) {

                            Text("🐾")
                                .font(.system(size: 55))

                            Text("아직 동료가 없어")
                                .font(.headline)

                            Text("탐험에서 몬스터를 포획해 보자!")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(30)
                        .background(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                    } else {

                        ForEach(game.ownedMonsters) { monster in

                            NavigationLink {
                                MonsterDetailView(monsterID: monster.id)
                            } label: {

                                HStack(spacing: 14) {

                                    Text(monster.emoji)
                                        .font(.system(size: 55))

                                    VStack(alignment: .leading, spacing: 5) {

                                        Text(monster.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)

                                        Text("\(monster.rarity.title) · 문제 보상 +\(monster.bonusGold)G")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)

                                        Text("Lv. \(monster.level)")
                                            .font(.caption.bold())
                                            .foregroundStyle(AppTheme.primary)

                                        HStack(spacing: 5) {

                                            ProgressView(value: monster.expProgress)
                                                .tint(AppTheme.primary)

                                            Text("\(monster.exp)/\(monster.requiredExp)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .monospacedDigit()
                                        }
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.bold())
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                }
                .padding()
            }
            .background(AppTheme.background)
            .navigationTitle("몬스터 도감")
        }
    }
}

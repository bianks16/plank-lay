import SwiftUI

struct CostEstimateView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage(DefaultsKey.currencySymbol) private var currency = "$"
    let roomID: UUID

    @State private var book = CostBook()
    @State private var didInit = false

    var body: some View {
        Group {
            if let room = store.room(roomID) {
                content(room)
            } else {
                EmptyStateView(icon: "dollarsign.circle", title: "No room", message: "Room not found.")
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitle("Cost Estimate", displayMode: .inline)
        .onAppear {
            if !didInit { book = store.costBook; didInit = true }
        }
        .onChange(of: book) { store.updateCostBook($0) }
    }

    private func content(_ room: RoomProject) -> some View {
        let est = room.estimate(costBook: book)
        return ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.m) {
                Card {
                    VStack(spacing: 6) {
                        Text("ROOM TOTAL").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        Text(Formatters.money(est.grandTotal, symbol: currency))
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.ok)
                        HStack(spacing: 16) {
                            Text("Materials \(Formatters.money(est.materialsTotal, symbol: currency))")
                            Text("Labor \(Formatters.money(est.laborTotal, symbol: currency))")
                        }
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }

                Card {
                    VStack(spacing: 8) {
                        SectionHeader(title: "Line items", icon: "list.bullet.rectangle")
                        ForEach(est.lines) { line in
                            HStack {
                                Text(line.label).font(Theme.medium(14)).foregroundColor(Theme.textPrimary)
                                Spacer()
                                Text("\(Formatters.decimal(line.quantity, digits: 1)) \(line.unit)")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                                Text(Formatters.money(line.total, symbol: currency))
                                    .font(Theme.semibold(14)).foregroundColor(Theme.textPrimary)
                                    .frame(width: 78, alignment: .trailing)
                            }
                            .padding(.vertical, 3)
                            if line.id != est.lines.last?.id { Divider().background(Theme.divider) }
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Unit prices", subtitle: "Shared across all rooms (\(currency))", icon: "tag")
                        HStack(spacing: 12) {
                            NumberField(title: "Pack", value: $book.boardPackPrice, unit: currency, digits: 2)
                            NumberField(title: "Underlay /m²", value: $book.underlayPricePerM2, unit: currency, digits: 2)
                        }
                        HStack(spacing: 12) {
                            NumberField(title: "Vapor /m²", value: $book.vaporPricePerM2, unit: currency, digits: 2)
                            NumberField(title: "Skirting /m", value: $book.skirtingPricePerM, unit: currency, digits: 2)
                        }
                        HStack(spacing: 12) {
                            NumberField(title: "Threshold", value: $book.thresholdPrice, unit: currency, digits: 2)
                            NumberField(title: "Labor /m²", value: $book.laborPerM2, unit: currency, digits: 2)
                        }
                    }
                }

                Card {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Project total").font(Theme.medium(14)).foregroundColor(Theme.textSecondary)
                            Text("\(store.rooms.count) rooms").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                        }
                        Spacer()
                        Text(Formatters.money(store.totalCost(), symbol: currency))
                            .font(Theme.title(22)).foregroundColor(Theme.blue)
                    }
                }
            }
            .padding(Theme.Space.m)
        }
    }
}

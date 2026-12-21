import SwiftUI

struct UPIAppPickerView: View {
    let onSelect: (UPIApp) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                UPIAppIconRow(onSelect: onSelect)
                    .cardStyle()
                .padding(CardMetrics.screenPadding)
            }
            .background(Color("ThemeBackground"))
            .navigationTitle("Pay with")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

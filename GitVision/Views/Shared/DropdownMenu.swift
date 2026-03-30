import SwiftUI

/// Custom dropdown menu component
struct DropdownMenu<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let menuContent: () -> Content

    var body: some View {
        Menu {
            menuContent()
        } label: {
            HStack(spacing: 4) {
                Text(title)
                Image(systemName: "chevron.down")
                    .font(.system(size: 10))
            }
        }
    }
}

/// Dropdown menu item
struct DropdownMenuItem: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
        }
    }
}

/// Segmented control style dropdown
struct SegmentedDropdown<Option: Hashable, Content: View>: View {
    @Binding var selection: Option
    let options: [Option]
    @ViewBuilder let label: (Option) -> Content

    var body: some View {
        Picker("", selection: $selection) {
            ForEach(options, id: \.self) { option in
                label(option)
                    .tag(option)
            }
        }
        .pickerStyle(.segmented)
    }
}

import SwiftUI

struct CommandPopoverItem: Identifiable {
    let id = UUID()
    let title: String
    let code: String
    let isDivider: Bool
    let action: () -> Void

    init(title: String, code: String, action: @escaping () -> Void) {
        self.title = title
        self.code = code
        self.isDivider = false
        self.action = action
    }

    private init(divider: Bool) {
        self.title = ""
        self.code = ""
        self.isDivider = divider
        self.action = {}
    }

    static var divider: CommandPopoverItem {
        CommandPopoverItem(divider: true)
    }
}

struct CommandPopoverView: View {
    let title: String
    let items: [CommandPopoverItem]
    let onDismiss: () -> Void

    @State private var hoveredID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.top, 8)
                .padding(.bottom, 4)

            Divider()
                .padding(.bottom, 2)

            ForEach(items) { item in
                if item.isDivider {
                    Divider()
                        .padding(.vertical, 3)
                        .padding(.horizontal, 8)
                } else {
                    Button {
                        item.action()
                        onDismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Text(item.title)
                                .font(.system(size: 12))
                                .foregroundStyle(.primary)

                            Spacer(minLength: 12)

                            Text(item.code)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .fill(Color.primary.opacity(0.06))
                                )
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(hoveredID == item.id ? Color.accentColor.opacity(0.14) : Color.clear)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        hoveredID = hovering ? item.id : (hoveredID == item.id ? nil : hoveredID)
                    }
                }
            }
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 6)
        .frame(minWidth: 245)
    }
}

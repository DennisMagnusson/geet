import SwiftUI

/// File icon based on file status
struct FileIcon: View {
    let status: FileStatus

    var body: some View {
        Image(systemName: iconName)
            .font(.system(size: 12))
            .foregroundColor(iconColor)
            .frame(width: 20)
    }

    private var iconName: String {
        switch status {
        case .added: return "plus.circle.fill"
        case .modified: return "pencil.circle.fill"
        case .deleted: return "minus.circle.fill"
        case .renamed: return "arrow.right.circle.fill"
        case .copied: return "doc.on.doc.fill"
        case .untracked: return "questionmark.circle.fill"
        case .unmerged: return "exclamationmark.triangle.fill"
        }
    }

    private var iconColor: Color {
        switch status {
        case .added: return .green
        case .modified: return .orange
        case .deleted: return .red
        case .renamed: return .blue
        case .copied: return .purple
        case .untracked: return .gray
        case .unmerged: return .yellow
        }
    }
}

/// Generic file type icon
struct FileTypeIcon: View {
    let fileName: String

    var body: some View {
        Image(systemName: iconName)
            .font(.system(size: 12))
            .foregroundColor(.secondary)
            .frame(width: 20)
    }

    private var iconName: String {
        let ext = (fileName as NSString).pathExtension.lowercased()

        switch ext {
        case "swift":
            return "swift"
        case "h", "m", "mm":
            return "hammer"
        case "py":
            return "chevron.left.forwardslash.chevron.right"
        case "js", "ts", "jsx", "tsx":
            return "curlybraces"
        case "html", "htm":
            return "globe"
        case "css", "scss", "sass":
            return "paintbrush"
        case "json", "yaml", "yml":
            return "list.bullet.rectangle"
        case "md", "markdown":
            return "doc.richtext"
        case "png", "jpg", "jpeg", "gif", "svg", "ico":
            return "photo"
        case "pdf":
            return "doc.fill"
        case "txt":
            return "doc.text"
        default:
            return "doc"
        }
    }
}

//
//  ContentView.swift
//  hotd0g
//
//  Created by Simon Münch on 7/24/26.
//

import SwiftUI

/// Captures the shim's logger block into an observable string for the UI.
final class Console: ObservableObject {
    @Published var output = ""

    func start() {
        hd_set_logger { [weak self] line in
            let text = line ?? ""
            DispatchQueue.main.async { self?.append(text) }
        }
    }

    func append(_ line: String) {
        output += line + "\n"
    }
}

struct ContentView: View {
    @StateObject private var console = Console()
    @State private var path = "/private/var/mobile/Media"
    @State private var connected = false
    @State private var containerLocation: ContainerLocation?
    @State private var containerError = ""
    @State private var showContainerError = false

    private let background = Color(red: 0.06, green: 0.09, blue: 0.13)
    private let panel = Color(red: 0.10, green: 0.14, blue: 0.19)
    private let accent = Color(red: 0.41, green: 0.91, blue: 0.72)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    connectionCard
                    targetCard
                    actionsCard
                    logCard
                }
                .padding(20)
            }
            .background(background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear { console.start() }
            .sheet(item: $containerLocation) { location in
                ContainerBrowserView(rootPath: location.path)
            }
            .alert("Unable to open containers", isPresented: $showContainerError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(containerError)
            }
        }
        .tint(accent)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "terminal.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(background)
                .frame(width: 52, height: 52)
                .background(accent, in: RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 3) {
                Text("hotd0g")
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Device research console")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
        }
        .padding(.bottom, 4)
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Connection", systemImage: "link")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(connected ? accent : .orange)
                        .frame(width: 8, height: 8)
                    Text(connected ? "Connected" : "Not connected")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(connected ? accent : .orange)
                }
            }

            Button(action: connect) {
                Label(connected ? "Reconnect" : "Connect to service", systemImage: "bolt.horizontal.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle(accent: accent, background: background))
        }
        .cardStyle(panel)
    }

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Target path", systemImage: "folder")
                .font(.headline)
                .foregroundStyle(.white)

            TextField("/private/var/mobile/Media", text: $path)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(.white)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(14)
                .background(background, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(.white.opacity(0.12))
                }

            Text("Used by the Photos and fid= actions below.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.55))
        }
        .cardStyle(panel)
    }

    private var actionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Actions", systemImage: "square.grid.2x2")
                .font(.headline)
                .foregroundStyle(.white)

            actionButton("Browse app containers", subtitle: "Open the containers folder", icon: "square.stack.3d.up", action: reachContainers)
            actionButton("Photos route", subtitle: "Use the target path", icon: "photo.on.rectangle", enabled: !path.isEmpty, action: reachPhotos)
            actionButton("fid= route", subtitle: "Use the target path", icon: "number.square", enabled: !path.isEmpty, action: reachFid)
            actionButton("App identity", subtitle: "Show bundle, OS, build and user ID", icon: "person.crop.circle", action: showIdentity)
        }
        .cardStyle(panel)
    }

    private func actionButton(_ title: String, subtitle: String, icon: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .padding(14)
            .background(background, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }

    private var logCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Activity log", systemImage: "text.alignleft")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Button("Clear") { console.output = "" }
                    .font(.caption.weight(.semibold))
                    .disabled(console.output.isEmpty)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    Text(console.output.isEmpty ? "Run an action to see its output here." : console.output)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(console.output.isEmpty ? Color.white.opacity(0.45) : Color.white.opacity(0.88))
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id("bottom")
                        .padding(14)
                }
                .frame(height: 260)
                .background(background, in: RoundedRectangle(cornerRadius: 12))
                .onChange(of: console.output) { _, _ in
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
        .cardStyle(panel)
    }

    // MARK: - actions

    func connect() {
        let r = asDict(hd_connect())
        connected = r.bool("ok")
        console.append("connect: ok=\(connected) control=\(r["control"] ?? "?")")
    }

    func reachPhotos() {
        if !connected { connect() }
        report(route: "photos", grant: asDict(hd_photos_grant(path)), resolvedKey: "url")
    }

    func reachFid() {
        if !connected { connect() }
        report(route: "fid=", grant: asDict(hd_fid_grant(path)), resolvedKey: "resolved")
    }

    func reachContainers() {
        if !connected { connect() }
        guard connected else {
            containerError = "The service did not connect. Check the activity log for details."
            showContainerError = true
            return
        }

        let grant = asDict(hd_photos_grant("/private/var/mobile/Containers/Data/Application"))
        let resolved = grant.str("url")
        guard grant.bool("ok"), !resolved.isEmpty else {
            containerError = String(describing: grant["error"] ?? grant["detail"] ?? "The folder could not be reached.")
            console.append("[containers] not reached: \(containerError)")
            showContainerError = true
            return
        }

        console.append("[containers] opened \(resolved)")
        containerLocation = ContainerLocation(path: resolved)
    }

    func showIdentity() {
        let r = asDict(hd_identity())
        console.append("identity: bundle=\(r["bundleID"] ?? "?") os=\(r["os"] ?? "?") build=\(r["build"] ?? "?") uid=\(r["uid"] ?? "?")")
    }

    /// Prove the reach: resolve the path, then list it, read one file, and show the
    /// write capability via access(W_OK) / the issued token class — never a destructive write.
    private func report(route: String, grant: [AnyHashable: Any], resolvedKey: String) {
        let ok = grant.bool("ok")
        let resolved = grant.str(resolvedKey)
        let tokenClass = grant["tokenClass"] as? String ?? "none"
        console.append("[\(route)] ok=\(ok) resolved=\(resolved.isEmpty ? "?" : resolved) token=\(tokenClass)")
        guard ok, !resolved.isEmpty else {
            console.append("[\(route)] not reached: \(grant["error"] ?? grant["detail"] ?? "?")")
            return
        }

        // Write capability WITHOUT writing: access(W_OK) + the sandbox-extension token class.
        let writable = asDict(hd_status(resolved)).bool("writable")
        console.append("[\(route)] W_OK=\(writable) (token class '\(tokenClass)') — write capability proven, nothing written")

        // List the reached container and read the head of the first regular file.
        let entries = asDict(hd_list(resolved))["entries"] as? [[AnyHashable: Any]] ?? []
        console.append("[\(route)] listed \(entries.count) entries")
        for e in entries.prefix(8) {
            console.append("    \(e.bool("isDir") ? "d" : "-") \(e.str("name"))")
        }
        if let file = entries.first(where: { !$0.bool("isDir") }), !file.str("name").isEmpty {
            let name = file.str("name")
            let rd = asDict(hd_read(resolved + "/" + name, 0, 64))
            if rd.bool("ok"), let data = rd["data"] as? Data {
                console.append("[\(route)] read \(data.count) B from \(name): \(data.map { String(format: "%02x", $0) }.prefix(16).joined())")
            } else {
                console.append("[\(route)] read \(name) failed: errno=\(rd["errnoValue"] ?? "?")")
            }
        }
    }
}

/// Small helpers to read the shim's NSDictionary results without the repeated casting.
private func asDict(_ v: Any?) -> [AnyHashable: Any] { v as? [AnyHashable: Any] ?? [:] }

private extension Dictionary where Key == AnyHashable {
    func str(_ k: String) -> String { self[k] as? String ?? "" }
    func bool(_ k: String) -> Bool { self[k] as? Bool ?? false }
}

private struct ContainerLocation: Identifiable {
    let id = UUID()
    let path: String
}

private struct DirectoryEntry: Identifiable {
    let path: String
    let name: String
    let isDirectory: Bool
    let size: Int64

    var id: String { path }

    init?(_ value: [AnyHashable: Any]) {
        guard let path = value["path"] as? String,
              let name = value["name"] as? String else { return nil }
        self.path = path
        self.name = name
        self.isDirectory = value.bool("isDir")
        self.size = (value["size"] as? NSNumber)?.int64Value ?? 0
    }
}

private struct ContainerBrowserView: View {
    let rootPath: String

    @Environment(\.dismiss) private var dismiss
    @State private var pathStack: [String] = []
    @State private var entries: [DirectoryEntry] = []
    @State private var error: String?

    private let background = Color(red: 0.06, green: 0.09, blue: 0.13)
    private let panel = Color(red: 0.10, green: 0.14, blue: 0.19)
    private let accent = Color(red: 0.41, green: 0.91, blue: 0.72)

    private var currentPath: String { pathStack.last ?? rootPath }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 10) {
                Text(currentPath)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.6))
                    .textSelection(.enabled)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                if let error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 20)
                }

                List {
                    if entries.isEmpty && error == nil {
                        Text("This folder is empty.")
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    ForEach(entries) { entry in
                        if entry.isDirectory {
                            Button {
                                pathStack.append(entry.path)
                                load()
                            } label: {
                                entryRow(entry)
                            }
                            .buttonStyle(.plain)
                        } else {
                            entryRow(entry)
                        }
                    }
                    .listRowBackground(panel)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .background(background.ignoresSafeArea())
            .navigationTitle(pathStack.count > 1 ? URL(fileURLWithPath: currentPath).lastPathComponent : "Containers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if pathStack.count > 1 {
                        Button {
                            pathStack.removeLast()
                            load()
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        load()
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                if pathStack.isEmpty {
                    pathStack = [rootPath]
                    load()
                }
            }
        }
        .tint(accent)
    }

    private func entryRow(_ entry: DirectoryEntry) -> some View {
        HStack(spacing: 12) {
            Image(systemName: entry.isDirectory ? "folder.fill" : "doc.fill")
                .foregroundStyle(accent)
                .frame(width: 24)
            Text(entry.name)
                .font(.subheadline)
                .foregroundStyle(.white)
                .lineLimit(2)
            Spacer(minLength: 8)
            if entry.isDirectory {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
            } else {
                Text(ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(.vertical, 6)
        .accessibilityLabel(entry.isDirectory ? "Folder, \(entry.name)" : "File, \(entry.name)")
    }

    private func load() {
        let result = asDict(hd_list(currentPath))
        let values = result["entries"] as? [[AnyHashable: Any]] ?? []
        entries = values.compactMap(DirectoryEntry.init)
        error = result.bool("ok") ? nil : "Unable to list this folder (errno \(result["errnoValue"] ?? "?"))."
    }
}

private extension View {
    func cardStyle(_ color: Color) -> some View {
        self
            .padding(18)
            .background(color, in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(.white.opacity(0.08))
            }
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let accent: Color
    let background: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundStyle(background)
            .padding(14)
            .background(accent, in: RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

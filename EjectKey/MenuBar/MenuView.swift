//
//  MenuView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/11/02.
//

import SwiftUI

struct MenuView: View {
    let model: AppModel
    
    private enum Item: Hashable {
        case volume(String)
        case unit(String)
        case ejectAll
        case settings
    }
    
    private struct Group: Identifiable {
        let id: String
        let title: String
        let unit: Unit?
        let volumes: [Volume]
    }
    
    private let settings = AppSettings.shared
    
    @State private var selection: Item?
    // Kept apart from the selection so that hovering does not scroll the list
    @State private var keyboardSelection: Item?
    @State private var areRowsMoving = false
    @State private var isOpen = false
    @State private var listHeight: CGFloat?
    @State private var ejectAllHeight: CGFloat?
    @State private var isEjectAllVisible = false
    @State private var screenHeight = NSScreen.main?.visibleFrame.height
    @FocusState private var isFocused: Bool
    
    @Environment(UpdaterViewModel.self) private var updaterViewModel
    
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
                .padding(.horizontal, MenuMetrics.inset * 2)
                .padding(.bottom, MenuMetrics.dividerPadding)
            ScrollViewReader { proxy in
                ScrollView {
                    volumeList
                        .animation(animation, value: volumeIds)
                        .onHeightChange { height in
                            withAnimation(animation) {
                                listHeight = height
                            }
                        }
                }
                .onChange(of: keyboardSelection) {
                    proxy.scrollTo(keyboardSelection)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(minHeight: 0, idealHeight: listHeight, maxHeight: listHeight)
            divider
            ejectAllSection
                .onHeightChange { height in
                    ejectAllHeight = height
                }
                .frame(height: isEjectAllVisible ? ejectAllHeight : 0, alignment: .top)
                .clipped()
                .opacity(isEjectAllVisible ? 1 : 0)
                .accessibilityHidden(!isEjectAllVisible)
                // The window does not follow heights animated with animation(_:value:)
                .onChange(of: showsEjectAll, initial: true) {
                    withAnimation(animation) {
                        isEjectAllVisible = showsEjectAll
                    }
                }
            row(.settings) {
                Text(.settings)
                    .foregroundStyle(MenuMetrics.textStyle)
            }
        }
        .padding(.bottom, MenuMetrics.inset)
        .frame(width: MenuMetrics.width)
        .frame(maxHeight: screenHeight)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: volumeIds) {
            areRowsMoving = true
        }
        .task(id: volumeIds) {
            try? await Task.sleep(for: .seconds(0.5))
            if !Task.isCancelled {
                areRowsMoving = false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            // The menu can be opened on another display each time
            screenHeight = NSScreen.main?.visibleFrame.height
        }
        .focusable()
        .focusEffectDisabled()
        .focused($isFocused)
        .onKeyPress(.downArrow) { moveSelection(by: 1) }
        .onKeyPress(.upArrow) { moveSelection(by: -1) }
        .onKeyPress(.return) { activateSelection() }
        .onKeyPress(.space) { activateSelection() }
        .onKeyPress(.escape) {
            dismiss()
            return .handled
        }
        .onAppear {
            isFocused = true
            // Changes made while the menu was closed should not animate
            DispatchQueue.main.async {
                isOpen = true
            }
        }
        .onDisappear {
            isOpen = false
        }
        .background {
            // Shortcuts inside a closed menu do not work
            VStack {
                Button(String(localized: .settings), action: showSettings)
                    .keyboardShortcut(",")
                Button(String(localized: .quitEjectkey), action: quitApp)
                    .keyboardShortcut("q")
            }
            .opacity(0)
            .accessibilityHidden(true)
        }
    }
    
    private var header: some View {
        Text(verbatim: "EjectKey")
            .fontWeight(.semibold)
            .foregroundStyle(MenuMetrics.textStyle)
            .frame(maxWidth: .infinity, alignment: .leading)
            // An overlay, so that the button does not make the header taller
            .overlay(alignment: .trailing) {
                moreMenu
            }
            .padding(.horizontal, MenuMetrics.inset * 2)
            .padding(.vertical, MenuMetrics.headerPadding)
    }
    
    private var moreMenu: some View {
        Menu {
            Button(String(localized: .aboutEjectkey), action: showAbout)
            Button(String(localized: .checkForUpdates), action: updaterViewModel.checkForUpdates)
                .disabled(!updaterViewModel.canCheckForUpdates)
            Divider()
            Button(String(localized: .quitEjectkey), action: quitApp)
        } label: {
            Image(systemName: "ellipsis.circle")
                .imageScale(.large)
                .foregroundStyle(.secondary)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }
    
    private var divider: some View {
        Divider()
            .padding(.horizontal, MenuMetrics.inset * 2)
            .padding(.vertical, MenuMetrics.dividerPadding)
    }
    
    private var ejectAllSection: some View {
        row(.ejectAll) {
            Text(.ejectAllVolumes)
                .foregroundStyle(MenuMetrics.textStyle)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
    
    private var volumeList: some View {
        VStack(alignment: .leading, spacing: 0) {
            if groups.isEmpty {
                Text(.noExternalVolumeConnected)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, MenuMetrics.rowPadding)
                    .padding(.horizontal, MenuMetrics.inset * 2)
                    .transition(.menuRow)
            }
            ForEach(groups) { group in
                if group.id != groups.first?.id {
                    divider
                        .transition(.menuRow)
                }
                heading(of: group)
                    .transition(.menuRow)
                ForEach(group.volumes, id: \.id) { volume in
                    volumeRow(volume)
                }
            }
        }
    }
    
    private func heading(of group: Group) -> some View {
        HStack(spacing: 0) {
            Text(group.title)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let unit = group.unit, showsEjectAll(in: unit) {
                let item = Item.unit(unit.devicePath)
                EjectButton(
                    label: String(localized: .ejectNumVolumes(count: unit.volumes.count)),
                    isSelected: selection == item
                ) {
                    activateUnlessMoving(item)
                }
                .background(
                    selection == item ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear),
                    in: .rect(cornerRadius: MenuMetrics.cornerRadius)
                )
                .onHover { select(item, isHovered: $0) }
                .id(item)
            }
        }
        .frame(height: MenuMetrics.headingHeight)
        .padding(.leading, MenuMetrics.inset * 2)
        .padding(.trailing, MenuMetrics.inset)
    }
    
    private func volumeRow(_ volume: Volume) -> some View {
        row(.volume(volume.id)) {
            VolumeLabel(
                volume: volume,
                isEjecting: model.ejectingVolumeIds.contains(volume.id),
                hasFailed: model.failedVolumeIds.contains(volume.id)
            )
        }
        // Has no effect inside the label of a button
        .help(volume.details)
        .contextMenu {
            Button(String(localized: .eject)) {
                model.eject(volume)
            }
            Button(String(localized: .showInFinder)) {
                NSWorkspace.shared.activateFileViewerSelecting([volume.url])
                dismiss()
            }
            Divider()
            Text(volume.details)
        }
    }
    
    // Disk images usually hold one volume, so a heading for each would only add noise
    private var groups: [Group] {
        let units = model.units.sorted(by: { $0.minNumber < $1.minNumber })
        let singleImages = units.filter({ $0.isDiskImage && $0.volumes.count == 1 })
        
        var groups = units.filter({ !$0.isDiskImage || $0.volumes.count > 1 }).map({ unit in
            Group(
                id: unit.devicePath,
                title: title(of: unit),
                unit: unit,
                volumes: unit.volumes.sorted(by: { $0.bsdName < $1.bsdName })
            )
        })
        if !singleImages.isEmpty {
            groups.append(Group(id: "diskImages", title: String(localized: .diskImage), unit: nil, volumes: singleImages.flatMap(\.volumes)))
        }
        return groups
    }
    
    private func title(of unit: Unit) -> String {
        if unit.isDiskImage {
            unit.volumes.first?.diskImageURL?.lastPathComponent ?? String(localized: .diskImage)
        } else {
            [
                "\(unit.deviceVendor) \(unit.deviceModel)".trimmingCharacters(in: .whitespaces),
                unit.size?.formattedAsSize ?? "",
            ].filter({ !$0.isEmpty }).joined(separator: "・")
        }
    }
    
    private var volumeIds: [String] {
        model.allVolumes.map(\.id)
    }
    
    private var animation: Animation? {
        isOpen && !reducesMotion ? .default : nil
    }
    
    private var showsEjectAll: Bool {
        settings.showEjectAllVolumesButton && model.units.count > 1
    }
    
    private func showsEjectAll(in unit: Unit) -> Bool {
        settings.showEjectAllVolumesInDiskButtons && unit.volumes.count > 1
    }
    
    private var items: [Item] {
        var items: [Item] = []
        for group in groups {
            if let unit = group.unit, showsEjectAll(in: unit) {
                items.append(.unit(unit.devicePath))
            }
            items += group.volumes.map({ .volume($0.id) })
        }
        if showsEjectAll {
            items.append(.ejectAll)
        }
        return items + [.settings]
    }
    
    private func row(_ item: Item, @ViewBuilder content: () -> some View) -> some View {
        MenuRow(isSelected: selection == item) {
            activateUnlessMoving(item)
        } onHover: { isHovered in
            select(item, isHovered: isHovered)
        } content: {
            content()
        }
        .id(item)
        .transition(.menuRow)
    }
    
    private func select(_ item: Item, isHovered: Bool) {
        if isHovered {
            selection = item
        } else if selection == item {
            selection = nil
        }
    }
    
    private func activateUnlessMoving(_ item: Item) {
        // Another volume may have just moved under the pointer
        if !areRowsMoving || item == .settings {
            activate(item)
        }
    }
    
    private func moveSelection(by offset: Int) -> KeyPress.Result {
        let items = items
        if let selection, let index = items.firstIndex(of: selection) {
            self.selection = items[(index + offset + items.count) % items.count]
        } else {
            selection = offset > 0 ? items.first : items.last
        }
        keyboardSelection = selection
        return .handled
    }
    
    private func activateSelection() -> KeyPress.Result {
        guard let selection, items.contains(selection) else {
            return .ignored
        }
        activate(selection)
        return .handled
    }
    
    private func activate(_ item: Item) {
        switch item {
        case .volume(let id):
            if let volume = model.allVolumes.first(where: { $0.id == id }) {
                model.eject(volume)
            }
        case .unit(let devicePath):
            if let unit = model.units.first(where: { $0.devicePath == devicePath }) {
                model.ejectAllVolumeInDisk(unit)
            }
        case .ejectAll:
            model.ejectAll()
        case .settings:
            showSettings()
        }
    }
    
    private func showSettings() {
        dismiss()
        openSettings()
        // A menu bar app is not activated by opening a window
        NSApp.activate(ignoringOtherApps: true)
    }
    
    private func showAbout() {
        settings.selectedSettingsPage = .about
        showSettings()
    }
    
    private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

extension AnyTransition {
    // Rows would otherwise overlap while the others move
    fileprivate static let menuRow = asymmetric(
        insertion: .opacity.animation(.default.delay(0.15)),
        removal: .opacity.animation(.default.speed(4))
    )
}

extension View {
    fileprivate func onHeightChange(_ action: @escaping (CGFloat) -> Void) -> some View {
        onGeometryChange(for: CGFloat.self, of: \.size.height, action: action)
    }
}

struct MenuView_Previews: PreviewProvider {
    static var previews: some View {
        MenuView(model: AppModel())
    }
}

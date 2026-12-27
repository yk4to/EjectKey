//
//  MenuRow.swift
//  EjectKey
//
//  Created by Yuta Kato on 2026/12/27.
//

import SwiftUI

// Matches the Wi-Fi and Bluetooth menus of macOS 27, which have no public style
enum MenuMetrics {
    static let width: CGFloat = 308
    static let iconSize: CGFloat = 26
    static let inset: CGFloat = 7
    static let headerPadding: CGFloat = 13
    static let rowPadding: CGFloat = 3
    static let headingHeight: CGFloat = 22
    static let dividerPadding: CGFloat = 5
    static let barWidth: CGFloat = 120
    static let barHeight: CGFloat = 4
    static let cornerRadius: CGFloat = 10
    // Plain primary is drawn darker than the text of the system menus
    static let textStyle = Color.primary.opacity(0.98)
}

struct MenuRow<Content: View>: View {
    let isSelected: Bool
    let action: () -> Void
    let onHover: (Bool) -> Void
    @ViewBuilder let content: Content
    
    var body: some View {
        Button(action: action) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, MenuMetrics.inset)
                .padding(.vertical, MenuMetrics.rowPadding)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .menuHighlight(isSelected: isSelected, onHover: onHover)
    }
}

struct VolumeLabel: View {
    let volume: Volume
    let isEjecting: Bool
    let hasFailed: Bool
    
    // Kept because the icon can no longer be read while the row fades out
    @State private var icon: NSImage
    @State private var capacity: (available: Int, total: Int)?
    @State private var openCount = 0
    
    init(volume: Volume, isEjecting: Bool, hasFailed: Bool) {
        self.volume = volume
        self.isEjecting = isEjecting
        self.hasFailed = hasFailed
        _icon = State(initialValue: volume.icon)
    }
    
    var body: some View {
        HStack {
            Image(nsImage: icon)
                .resizable()
                .frame(width: MenuMetrics.iconSize, height: MenuMetrics.iconSize)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(volume.name)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .foregroundStyle(MenuMetrics.textStyle)
                    Spacer()
                    status
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
                // The free space of a volume that cannot be written to is of no use
                if !volume.isReadOnly {
                    HStack {
                        CapacityBar(usedFraction: usedFraction)
                        Text(availableText)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if isEjecting {
                ProgressView()
                    .controlSize(.small)
            } else {
                Image(systemName: "eject.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .task(id: openCount) {
            let capacity = await volume.getCapacity()
            if !Task.isCancelled {
                self.capacity = capacity
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            openCount += 1
        }
    }
    
    @ViewBuilder private var status: some View {
        if isEjecting {
            Text(.ejecting)
        } else if hasFailed {
            HStack(spacing: MenuMetrics.rowPadding) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .accessibilityHidden(true)
                Text(.couldNotEject)
            }
            .foregroundStyle(MenuMetrics.textStyle)
        }
    }
    
    private var usedFraction: Double {
        capacity.map({ min(max(1 - Double($0.available) / Double($0.total), 0), 1) }) ?? 0
    }
    
    // A space keeps the height of the row until the capacity is known
    private var availableText: String {
        capacity.map({ String(localized: .available(capacity: $0.available.formattedAsSize)) }) ?? " "
    }
}

struct CapacityBar: View {
    let usedFraction: Double
    
    var body: some View {
        Capsule()
            .fill(.quaternary)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(.secondary)
                    .frame(width: MenuMetrics.barWidth * usedFraction)
            }
            .clipShape(.capsule)
            // The same width in every row, so that the bars can be compared
            .frame(width: MenuMetrics.barWidth, height: MenuMetrics.barHeight)
            .accessibilityHidden(true)
    }
}

struct EjectButton: View {
    let label: String
    var isSelected = false
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: "eject.fill")
                .foregroundStyle(isHovered || isSelected ? .primary : .secondary)
                .padding(.horizontal, MenuMetrics.inset)
                // Larger than the symbol so that it is easy to click
                .frame(width: MenuMetrics.iconSize + MenuMetrics.inset, height: MenuMetrics.headingHeight, alignment: .trailing)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .help(label)
        .accessibilityLabel(label)
    }
}

extension View {
    fileprivate func menuHighlight(isSelected: Bool, onHover: @escaping (Bool) -> Void) -> some View {
        background(
            isSelected ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear),
            in: .rect(cornerRadius: MenuMetrics.cornerRadius)
        )
        .onHover(perform: onHover)
        .padding(.horizontal, MenuMetrics.inset)
    }
}

nonisolated extension Int {
    // Three digits are enough to recognize a disk
    var formattedAsSize: String {
        var unit = 1
        while self / unit >= 1000 {
            unit *= 10
        }
        let rounded = (self + unit / 2) / unit * unit
        return rounded.formatted(.byteCount(style: .file, spellsOutZero: false))
    }
}

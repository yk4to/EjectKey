//
//  UnifiedToolbarStyle.swift
//  EjectKey
//
//  Created by Yuta Kato on 2026/12/26.
//

import SwiftUI

// The Settings scene ignores windowToolbarStyle(_:)
struct UnifiedToolbarStyle: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowObservingView()
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {}
    
    private final class WindowObservingView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.toolbarStyle = .unified
        }
    }
}

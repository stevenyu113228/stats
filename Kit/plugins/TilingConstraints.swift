//
//  TilingConstraints.swift
//  Kit
//
//  Created by Serhiy Mytrovtsiy on 04/07/2026.
//  Using Swift 6.0.
//  Running on macOS 26.3.
//
//  Copyright © 2026 Serhiy Mytrovtsiy. All rights reserved.
//

import Cocoa

// Workaround for the WindowServer "Invalid window" log spam on macOS Tahoe (#3212, #2829).
//
// On Tahoe every layout pass on an NSStatusBarWindow schedules a tiling-constraints sync
// (-[NSWindow(NSFullScreen) _refreshTilingConstraints:]) that calls
// SLSPackagesSetWindowConstraints with the window number. A status bar window has no regular
// server-side window on Tahoe (the low 32 bits of its windowNumber are zero), so WindowServer
// rejects every call and logs "_CGXPackagesSetWindowConstraints: Invalid window" on each
// widget update. The gate (-[NSWindow(NSFullScreen) _needsTilingConstraintUpdate]) returns
// true whenever the app is inactive, which for a menu bar app is almost always.
//
// A status bar window can never participate in full-screen tiling, so the sync is skipped
// for NSStatusBarWindow only. Can be disabled with:
// `defaults write eu.exelban.Stats disable_tilingConstraints_workaround -bool true`
public struct TilingConstraintsWorkaround {
    public static func install() {
        guard #available(macOS 26.0, *) else { return }
        guard !Store.shared.bool(key: "disable_tilingConstraints_workaround", defaultValue: false) else {
            info("tiling constraints workaround is disabled by the user")
            return
        }

        guard let cls = NSClassFromString("NSStatusBarWindow") else { return }
        let selector = NSSelectorFromString("_needsTilingConstraintUpdate")
        guard let method = class_getInstanceMethod(cls, selector) else { return }

        let returnFalse: @convention(block) (AnyObject) -> Bool = { _ in false }
        let imp = imp_implementationWithBlock(returnFalse)

        if !class_addMethod(cls, selector, imp, method_getTypeEncoding(method)) {
            method_setImplementation(method, imp)
        }

        info("tiling constraints workaround installed for NSStatusBarWindow")
    }
}

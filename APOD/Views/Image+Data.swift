//
//  Image+Data.swift
//  APOD
//
//  Builds a SwiftUI `Image` from raw bytes (cached image data), across
//  UIKit/AppKit so the shared-platform target keeps compiling.
//

import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Image {
    /// Creates an image from cached bytes, or returns nil if they can't be decoded.
    init?(platformData data: Data) {
        #if canImport(UIKit)
        guard let image = UIImage(data: data) else { return nil }
        self.init(uiImage: image)
        #elseif canImport(AppKit)
        guard let image = NSImage(data: data) else { return nil }
        self.init(nsImage: image)
        #else
        return nil
        #endif
    }
}

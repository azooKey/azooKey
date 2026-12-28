//
//  ThemeColor.swift
//  azooKey
//
//  Created by ensan on 2021/02/08.
//  Copyright © 2021 ensan. All rights reserved.
//

import CoreGraphics
import Foundation
import SwiftUI

public enum ThemeColor<SystemColor: ApplicationSpecificColor>: Sendable {
    case color(Color, blendMode: BlendMode = .normal)
    case system(SystemColor, blendMode: BlendMode = .normal)
    case dynamic(DynamicColor, blendMode: BlendMode = .normal)

    public var color: Color {
        switch self {
        case let .color(color, _):
            color
        case let .system(systemColor, _):
            systemColor.color
        case let .dynamic(dynamicColor, _):
            dynamicColor.color
        }
    }

    public var blendMode: BlendMode {
        switch self {
        case let .color(_, blendMode), let .system(_, blendMode), let .dynamic(_, blendMode):
            blendMode
        }
    }

    public enum DynamicColor: String, Codable, CaseIterable, Sendable {
        case accentColor
        case black
        case blue
        case clear
        case gray
        case green
        case orange
        case pink
        case primary
        case purple
        case red
        case secondary
        case yellow
        case white

        var color: Color {
            switch self {
            case .accentColor: .accentColor
            case .black: .black
            case .blue: .blue
            // デフォルトの`.clear`は当たり判定が失われるため、透明に近いが透明ではないビューで置き換える
            case .clear: Color(white: 0, opacity: 0.001)
            case .gray: .gray
            case .green: .green
            case .orange: .orange
            case .pink: .pink
            case .primary: .primary
            case .purple: .purple
            case .red: .red
            case .secondary: .secondary
            case .yellow: .yellow
            case .white: .white
            }
        }
    }
}

extension ThemeColor: Codable, Equatable {
    enum DecodeError: Error {
        case emptyData
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)

        let color = try values.decodeIfPresent(Color.self, forKey: .color)
        let systemColor = try values.decodeIfPresent(SystemColor.self, forKey: .systemColor)
        let dynamicColor = try values.decodeIfPresent(DynamicColor.self, forKey: .dynamicColor)

        if let color {
            self = .color(color)
        } else if let systemColor = systemColor {
            self = .system(systemColor)
        } else if let dynamicColor = dynamicColor {
            self = .dynamic(dynamicColor)
        } else {
            throw DecodeError.emptyData
        }
    }

    enum CodingKeys: String, CodingKey {
        case color
        case systemColor
        case dynamicColor
    }

    /// - warning: 現在、`blendMode`の値は明示的に保存していない。このため、設定で`blendMode`を制御するためには追加の対応を要する。
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        var color: Color?
        var systemColor: SystemColor?
        var dynamicColor: DynamicColor?
        switch self {
        case let .color(_color, _):
            if let matchedDynamicColor = DynamicColor.allCases.first(where: {$0.color == _color}) {
                dynamicColor = matchedDynamicColor
            } else {
                color = _color
            }
        case let .system(_systemColor, _):
            systemColor = _systemColor
        case let .dynamic(_dynamicColor, _):
            dynamicColor = _dynamicColor
        }

        try container.encode(color, forKey: .color)
        try container.encode(systemColor, forKey: .systemColor)
        try container.encode(dynamicColor, forKey: .dynamicColor)
    }

}

extension Color: Codable {
    enum EncodeError: Error {
        case dynamicColor(Color)
        case unsupportedColorSpace(Color)
    }

    private static let themeColorSpace = CGColorSpace(name: CGColorSpace.extendedDisplayP3)!

    enum CodingKeys: String, CodingKey {
        case red
        case green
        case blue
        case opacity
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let red = try values.decode(Double.self, forKey: .red)
        let green = try values.decode(Double.self, forKey: .green)
        let blue = try values.decode(Double.self, forKey: .blue)
        let opacity = try values.decode(Double.self, forKey: .opacity)
        guard let color = CGColor(colorSpace: Self.themeColorSpace, components: [red, green, blue, opacity]) else {
            throw DecodingError.dataCorruptedError(forKey: .red, in: values, debugDescription: "Invalid Display P3 color")
        }
        self.init(cgColor: color)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        guard let cgColor = self.cgColor else {
            throw EncodeError.dynamicColor(self)
        }
        // 既存のテーマ形式ではRGB値をDisplay P3として読み込む。
        guard let rgba = cgColor.converted(to: Self.themeColorSpace, intent: .defaultIntent, options: nil)?.components,
              rgba.count == 4 else {
            throw EncodeError.unsupportedColorSpace(self)
        }
        try container.encode(rgba[0], forKey: .red)
        try container.encode(rgba[1], forKey: .green)
        try container.encode(rgba[2], forKey: .blue)
        try container.encode(rgba[3], forKey: .opacity)
    }
}

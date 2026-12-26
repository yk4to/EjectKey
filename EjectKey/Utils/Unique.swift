//
//  Unique.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import Foundation

// ref: https://stackoverflow.com/questions/27624331/unique-values-of-array-in-swift

nonisolated extension Array where Element: Equatable {
    var unique: [Element] {
        var uniqueValues: [Element] = []
        forEach { item in
            guard !uniqueValues.contains(item) else { return }
            uniqueValues.append(item)
        }
        return uniqueValues
    }
}

//
//  DailyListItem.swift
//  Dailys
//
//  Created by Lena Frez on 2/18/26.
//

import SwiftUI
import Foundation

struct DailyListItem: Identifiable, Equatable {
    let id: String
    let title: String
    var isCompleted: Bool = false
}

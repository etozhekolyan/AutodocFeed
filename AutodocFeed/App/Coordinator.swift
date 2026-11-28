//
//  Coordinator.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Базовый протокол координатора в flow-навигации.
/// Координатор инкапсулирует логику перехода между экранами, снимая эту обязанность с ViewController'ов.
/// Привязан к `MainActor`, так как работает напрямую с UIKit.
@MainActor
protocol Coordinator: AnyObject {
    /// Запускает flow: создаёт корневой экран и вкладывает его в окно/навигацию.
    func start()
}

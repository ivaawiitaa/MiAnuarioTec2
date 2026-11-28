//
//  MiAnuarioTecApp.swift
//  MiAnuarioTec
//
//  Punto de inicio de la app.
//

import SwiftUI
import CoreData

@main
struct MiAnuarioTecApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ListaRecuerdosView()
                //se comparte la base de datos con todas las pantallas
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .tint(.indigo)
        }
    }
}

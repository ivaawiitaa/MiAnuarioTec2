//
//  Persistence.swift
//  MiAnuarioTec
//
//  Prepara Core Data (igual que en FerreteraCD).
//  Los recuerdos se guardan en una base de datos dentro del iPhone,
//  por eso siguen ahí aunque se cierre la app.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    //datos de ejemplo solo para el #Preview de Xcode
    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        let ejemplo = Recuerdo(context: viewContext)
        ejemplo.id = UUID()
        ejemplo.titulo = "Primer día en el Tec"
        ejemplo.descripcion = "Llegamos temprano y recorrimos todo el campus."
        ejemplo.lugar = "Explanada principal"
        ejemplo.categoria = "Momento"
        ejemplo.fecha = .now
        ejemplo.favorito = true
        try? viewContext.save()
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        //el nombre debe ser igual al del archivo MiAnuarioTec.xcdatamodeld
        container = NSPersistentContainer(name: "MiAnuarioTec")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            //en lugar de cerrar la app (fatalError) solo mostramos el error en consola
            if let error {
                print("No se pudo abrir la base de datos: \(error.localizedDescription)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}

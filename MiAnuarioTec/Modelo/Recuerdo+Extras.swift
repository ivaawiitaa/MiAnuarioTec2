//
//  Recuerdo+Extras.swift
//  MiAnuarioTec
//
//  La clase Recuerdo la crea Xcode automáticamente a partir del archivo
//  MiAnuarioTec.xcdatamodeld. Aquí solo le agregamos funciones de ayuda.
//

import SwiftUI
import CoreData

extension Recuerdo {
    //categorías que se pueden elegir en el formulario
    static let categorias = ["Momento", "Viaje", "Lugar favorito", "Evento Tec", "Amigos"]

    //ícono de SF Symbols para cada categoría
    static func simbolo(de categoria: String) -> String {
        switch categoria {
        case "Viaje": return "airplane"
        case "Lugar favorito": return "star.fill"
        case "Evento Tec": return "graduationcap.fill"
        case "Amigos": return "person.3.fill"
        default: return "camera.fill"
        }
    }

    //convierte los bytes guardados en una imagen que SwiftUI puede mostrar
    var imagen: UIImage? {
        guard let foto else { return nil }
        return UIImage(data: foto)
    }

    var fechaTexto: String {
        (fecha ?? .now).formatted(date: .long, time: .omitted)
    }

    //borra el recuerdo y también su archivo de audio
    func eliminar(en contexto: NSManagedObjectContext) {
        if let audio {
            AudioRecuerdo.borrarArchivo(audio)
        }
        contexto.delete(self)
        do {
            try contexto.save()
        } catch {
            contexto.rollback()
            print("No se pudo eliminar: \(error.localizedDescription)")
        }
    }
}

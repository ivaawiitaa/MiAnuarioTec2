//
//  UbicacionGPS.swift
//  MiAnuarioTec
//
//  SENSOR 1: GPS.
//  Obtiene la latitud y longitud del lugar donde se registra el recuerdo.
//

import CoreLocation
import Observation

@Observable
class UbicacionGPS {
    var buscando = false
    var mensaje = ""

    private let manager = CLLocationManager()

    //pide permiso y espera la primera ubicación que mande el GPS
    func obtenerUbicacion() async -> CLLocationCoordinate2D? {
        //muestra la alerta de permiso (el texto está en Info: NSLocationWhenInUseUsageDescription)
        manager.requestWhenInUseAuthorization()
        buscando = true
        mensaje = "Buscando tu ubicación…"
        defer { buscando = false }

        do {
            //liveUpdates va mandando ubicaciones; tomamos la primera y nos detenemos
            for try await actualizacion in CLLocationUpdate.liveUpdates() {
                if actualizacion.authorizationDenied {
                    mensaje = "Permiso de ubicación denegado. Actívalo en Ajustes > Mi Anuario Tec."
                    return nil
                }
                if let posicion = actualizacion.location {
                    mensaje = "Ubicación guardada ✅"
                    return posicion.coordinate
                }
            }
        } catch {
            mensaje = "No se pudo obtener la ubicación."
        }
        return nil
    }
}

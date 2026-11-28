//
//  SensorMovimiento.swift
//  MiAnuarioTec
//
//  SENSOR 2: Acelerómetro (igual que en SpaceInvaders).
//  Sirve para que la tarjeta del recuerdo se incline cuando
//  el usuario mueve el teléfono.
//

import CoreMotion
import Observation

@Observable
class SensorMovimiento {
    //valores entre -1 y 1 aproximadamente
    var inclinacionX = 0.0
    var inclinacionY = 0.0
    var disponible = false

    private let motion = CMMotionManager()
    //posición en la que el usuario sostiene el teléfono al abrir la pantalla
    private var referenciaY: Double?

    func iniciar() {
        disponible = motion.isAccelerometerAvailable
        referenciaY = nil
        if disponible && !motion.isAccelerometerActive {
            motion.accelerometerUpdateInterval = 1.0 / 30.0
            motion.startAccelerometerUpdates()
        }
    }

    func detener() {
        motion.stopAccelerometerUpdates()
    }

    //se llama varias veces por segundo desde la vista (con un Timer)
    func leer() {
        guard let datos = motion.accelerometerData else { return }
        if referenciaY == nil {
            referenciaY = datos.acceleration.y
        }
        inclinacionX = datos.acceleration.x
        inclinacionY = datos.acceleration.y - (referenciaY ?? 0)
    }
}

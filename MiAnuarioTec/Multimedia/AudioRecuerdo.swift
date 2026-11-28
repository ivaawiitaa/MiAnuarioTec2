//
//  AudioRecuerdo.swift
//  MiAnuarioTec
//
//  MULTIMEDIA: graba un audio corto (ambiente, canción que sonaba, una voz)
//  y lo reproduce. El audio se guarda como archivo .m4a en la carpeta
//  Documents de la app; en Core Data solo se guarda el nombre del archivo.
//

import AVFoundation
import Observation

@Observable
class AudioRecuerdo {
    var grabando = false
    var reproduciendo = false

    private var grabadora: AVAudioRecorder?
    private var reproductor: AVAudioPlayer?

    //ruta completa del archivo dentro de la app
    static func url(de nombre: String) -> URL {
        URL.documentsDirectory.appending(path: nombre)
    }

    static func borrarArchivo(_ nombre: String) {
        try? FileManager.default.removeItem(at: url(de: nombre))
    }

    //muestra la alerta de permiso del micrófono (texto en NSMicrophoneUsageDescription)
    func pedirPermiso() async -> Bool {
        await AVAudioApplication.requestRecordPermission()
    }

    //empieza a grabar y regresa el nombre del archivo nuevo
    func empezarGrabacion() -> String? {
        let nombre = UUID().uuidString + ".m4a"
        let ajustes: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]
        do {
            let sesion = AVAudioSession.sharedInstance()
            try sesion.setCategory(.playAndRecord, mode: .default, options: .defaultToSpeaker)
            try sesion.setActive(true)
            grabadora = try AVAudioRecorder(url: Self.url(de: nombre), settings: ajustes)
            grabadora?.record()
            grabando = true
            return nombre
        } catch {
            print("No se pudo grabar: \(error.localizedDescription)")
            return nil
        }
    }

    func detenerGrabacion() {
        grabadora?.stop()
        grabando = false
    }

    //botón de reproducir / detener
    func alternarReproduccion(de nombre: String) {
        if reproduciendo {
            detenerReproduccion()
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
            reproductor = try AVAudioPlayer(contentsOf: Self.url(de: nombre))
            reproductor?.play()
            reproduciendo = true
        } catch {
            print("No se pudo reproducir: \(error.localizedDescription)")
        }
    }

    func detenerReproduccion() {
        reproductor?.stop()
        reproduciendo = false
    }

    //se usa con un Timer para regresar el botón a "Reproducir" cuando termina el audio
    func revisarSiTermino() {
        if reproduciendo && reproductor?.isPlaying == false {
            reproduciendo = false
        }
    }
}

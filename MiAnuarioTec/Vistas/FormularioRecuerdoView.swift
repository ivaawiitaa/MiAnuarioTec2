//
//  FormularioRecuerdoView.swift
//  MiAnuarioTec
//
//  PANTALLA 3: formulario para crear un recuerdo nuevo o editar uno.
//  Aquí se usan: foto de la galería, grabación de audio, GPS y validaciones.
//

import SwiftUI
import PhotosUI
import CoreData

struct FormularioRecuerdoView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    //si es nil se crea uno nuevo, si no, se edita este
    let recuerdo: Recuerdo?

    //campos del formulario
    @State private var titulo = ""
    @State private var descripcion = ""
    @State private var lugar = ""
    @State private var categoria = Recuerdo.categorias[0]
    @State private var fecha = Date.now
    @State private var foto: Data?
    @State private var audio: String?
    @State private var latitud: Double?
    @State private var longitud: Double?

    @State private var seleccionFoto: PhotosPickerItem?
    @State private var gps = UbicacionGPS()
    @State private var grabadora = AudioRecuerdo()
    @State private var pedirUbicacion = 0
    @State private var datosCargados = false

    @State private var mensaje = ""
    @State private var mostrarAlerta = false

    var body: some View {
        NavigationStack {
            Form {
                seccionFoto

                Section("Datos del recuerdo") {
                    TextField("Título (obligatorio)", text: $titulo)
                    TextField("Lugar (ej. Biblioteca, Cancún…)", text: $lugar)
                    TextField("¿Qué pasó? ¿Con quién estabas?", text: $descripcion, axis: .vertical)
                        .lineLimit(3...6)
                    Picker("Categoría", selection: $categoria) {
                        ForEach(Recuerdo.categorias, id: \.self) { opcion in
                            Label(opcion, systemImage: Recuerdo.simbolo(de: opcion)).tag(opcion)
                        }
                    }
                    //no se permite elegir una fecha del futuro
                    DatePicker("Fecha", selection: $fecha, in: ...Date.now, displayedComponents: .date)
                }

                seccionAudio
                seccionUbicacion
            }
            .navigationTitle(recuerdo == nil ? "Nuevo recuerdo" : "Editar recuerdo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { cancelar() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .bold()
                }
            }
            .onAppear { cargarDatos() }
            //cuando el usuario elige una foto de la galería
            .onChange(of: seleccionFoto) {
                Task { await cargarFoto() }
            }
            //cada vez que cambia pedirUbicacion se vuelve a leer el GPS
            .task(id: pedirUbicacion) {
                guard pedirUbicacion > 0 else { return }
                if let coordenada = await gps.obtenerUbicacion() {
                    latitud = coordenada.latitude
                    longitud = coordenada.longitude
                }
            }
            .alert("Aviso", isPresented: $mostrarAlerta) {
                Button("Aceptar", role: .cancel) { }
            } message: {
                Text(mensaje)
            }
        }
    }

    // MARK: - Secciones del formulario

    private var seccionFoto: some View {
        Section("Fotografía (obligatoria)") {
            PhotosPicker(selection: $seleccionFoto, matching: .images) {
                if let foto, let imagen = UIImage(data: foto) {
                    //mismo arreglo que en el detalle: la foto va en overlay
                    //para que no ensanche la pantalla
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                        .overlay {
                            Image(uiImage: imagen)
                                .resizable()
                                .scaledToFill()
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .contentShape(Rectangle())
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.largeTitle)
                        Text("Toca para elegir una foto de tu galería")
                            .font(.subheadline)
                    }
                    .frame(height: 160)
                    .frame(maxWidth: .infinity)
                    .background(Color.indigo.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var seccionAudio: some View {
        Section {
            Button {
                Task { await alternarGrabacion() }
            } label: {
                Label(grabadora.grabando ? "Detener grabación" : (audio == nil ? "Grabar audio" : "Grabar de nuevo"),
                      systemImage: grabadora.grabando ? "stop.circle.fill" : "mic.circle.fill")
                    .foregroundStyle(grabadora.grabando ? .red : .indigo)
            }

            if grabadora.grabando {
                Label("Grabando… habla o deja que se escuche el ambiente", systemImage: "waveform")
                    .foregroundStyle(.red)
            } else if let audio {
                Button {
                    grabadora.alternarReproduccion(de: audio)
                } label: {
                    Label(grabadora.reproduciendo ? "Detener" : "Escuchar audio",
                          systemImage: grabadora.reproduciendo ? "stop.fill" : "play.fill")
                }
                Button("Quitar audio", role: .destructive) {
                    grabadora.detenerReproduccion()
                    borrarAudioNoGuardado()
                    self.audio = nil
                }
            }
        } header: {
            Text("Audio (opcional)")
        } footer: {
            Text("Graba un clip corto: el ambiente, la canción que sonaba o un mensaje.")
        }
    }

    private var seccionUbicacion: some View {
        Section("Ubicación GPS (opcional)") {
            Button {
                pedirUbicacion += 1
            } label: {
                Label("Usar mi ubicación actual", systemImage: "location.fill")
            }
            .disabled(gps.buscando)

            if gps.buscando {
                ProgressView(gps.mensaje)
            } else if !gps.mensaje.isEmpty {
                Text(gps.mensaje)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let latitud, let longitud {
                Text("Lat: \(latitud, specifier: "%.5f")  Lon: \(longitud, specifier: "%.5f")")
                    .font(.caption.monospaced())
                Button("Quitar ubicación", role: .destructive) {
                    self.latitud = nil
                    self.longitud = nil
                }
            }
        }
    }

    // MARK: - Funciones

    private func avisar(_ texto: String) {
        mensaje = texto
        mostrarAlerta = true
    }

    //si se está editando, llena los campos con los datos guardados
    private func cargarDatos() {
        guard !datosCargados else { return }
        datosCargados = true

        if let recuerdo {
            titulo = recuerdo.titulo ?? ""
            descripcion = recuerdo.descripcion ?? ""
            lugar = recuerdo.lugar ?? ""
            categoria = recuerdo.categoria ?? Recuerdo.categorias[0]
            fecha = recuerdo.fecha ?? .now
            foto = recuerdo.foto
            audio = recuerdo.audio
            if recuerdo.tieneUbicacion {
                latitud = recuerdo.latitud
                longitud = recuerdo.longitud
            }
        } else {
            //en un recuerdo nuevo se pide la ubicación automáticamente
            pedirUbicacion = 1
        }
    }

    private func cargarFoto() async {
        guard let seleccionFoto else { return }
        if let datos = try? await seleccionFoto.loadTransferable(type: Data.self),
           let imagen = UIImage(data: datos) {
            //se comprime a JPG para que no ocupe tanto espacio
            foto = imagen.jpegData(compressionQuality: 0.7)
        } else {
            avisar("No se pudo abrir la imagen. Intenta con otra.")
        }
    }

    private func alternarGrabacion() async {
        if grabadora.grabando {
            grabadora.detenerGrabacion()
            return
        }
        grabadora.detenerReproduccion()
        guard await grabadora.pedirPermiso() else {
            avisar("Para grabar audio activa el micrófono en Ajustes > Mi Anuario Tec.")
            return
        }
        if let nuevo = grabadora.empezarGrabacion() {
            borrarAudioNoGuardado()
            audio = nuevo
        } else {
            avisar("No se pudo iniciar la grabación.")
        }
    }

    //borra un audio grabado en este formulario que todavía no se guardó
    private func borrarAudioNoGuardado() {
        if let audio, audio != recuerdo?.audio {
            AudioRecuerdo.borrarArchivo(audio)
        }
    }

    private func cancelar() {
        grabadora.detenerGrabacion()
        grabadora.detenerReproduccion()
        borrarAudioNoGuardado()
        dismiss()
    }

    private func guardar() {
        //VALIDACIONES: evitan registros incompletos
        let tituloLimpio = titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard tituloLimpio.count >= 3 else {
            avisar("El título debe tener al menos 3 letras.")
            return
        }
        guard tituloLimpio.count <= 60 else {
            avisar("El título no puede tener más de 60 letras.")
            return
        }
        guard let foto else {
            avisar("Elige una fotografía de tu galería para el recuerdo.")
            return
        }
        guard descripcion.count <= 500 else {
            avisar("La descripción no puede tener más de 500 caracteres.")
            return
        }
        guard !grabadora.grabando else {
            avisar("Detén la grabación de audio antes de guardar.")
            return
        }
        grabadora.detenerReproduccion()

        //si es nuevo se crea, si no, se modifica el que ya existe
        let registro = recuerdo ?? Recuerdo(context: viewContext)
        let audioAnterior = recuerdo?.audio
        if recuerdo == nil {
            registro.id = UUID()
            registro.favorito = false
        }
        registro.titulo = tituloLimpio
        registro.descripcion = descripcion.trimmingCharacters(in: .whitespacesAndNewlines)
        registro.lugar = lugar.trimmingCharacters(in: .whitespacesAndNewlines)
        registro.categoria = categoria
        registro.fecha = fecha
        registro.foto = foto
        registro.audio = audio
        registro.tieneUbicacion = latitud != nil
        registro.latitud = latitud ?? 0
        registro.longitud = longitud ?? 0

        do {
            try viewContext.save()
            //si se cambió o quitó el audio, se borra el archivo viejo
            if let audioAnterior, audioAnterior != audio {
                AudioRecuerdo.borrarArchivo(audioAnterior)
            }
            dismiss()
        } catch {
            viewContext.rollback()
            avisar("No se pudo guardar: \(error.localizedDescription)")
        }
    }
}

#Preview {
    FormularioRecuerdoView(recuerdo: nil)
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

//
//  DetalleRecuerdoView.swift
//  MiAnuarioTec
//
//  PANTALLA 2: detalle de un recuerdo.
//   - La foto es una "tarjeta" que se inclina con el acelerómetro.
//   - Doble tap en la foto -> marcar como favorito.
//   - Botón para reproducir el audio del recuerdo.
//   - Mapa con la ubicación guardada por el GPS.
//

import SwiftUI
import MapKit
import Combine
import CoreData

struct DetalleRecuerdoView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    //@ObservedObject hace que la pantalla se actualice si el recuerdo se edita
    @ObservedObject var recuerdo: Recuerdo

    @State private var sensor = SensorMovimiento()
    @State private var audio = AudioRecuerdo()
    @State private var efectoActivo = true
    @State private var mostrarCorazon = false
    @State private var mostrarEditar = false
    @State private var confirmarEliminar = false

    //reloj que lee el acelerómetro 30 veces por segundo (como en SpaceInvaders)
    private let reloj = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                tarjetaFoto
                informacionSensor

                //datos del recuerdo
                VStack(alignment: .leading, spacing: 8) {
                    Text(recuerdo.titulo ?? "Sin título")
                        .font(.largeTitle)
                        .bold()
                    Label(recuerdo.categoria ?? "Momento",
                          systemImage: Recuerdo.simbolo(de: recuerdo.categoria ?? ""))
                        .foregroundStyle(.indigo)
                    Label(recuerdo.fechaTexto, systemImage: "calendar")
                        .foregroundStyle(.secondary)
                    if let lugar = recuerdo.lugar, !lugar.isEmpty {
                        Label(lugar, systemImage: "mappin.and.ellipse")
                            .foregroundStyle(.secondary)
                    }
                    if let descripcion = recuerdo.descripcion, !descripcion.isEmpty {
                        Text(descripcion)
                            .padding(.top, 4)
                    }
                }

                seccionAudio
                seccionMapa

                //botones de acciones
                HStack {
                    Button {
                        mostrarEditar = true
                    } label: {
                        Label("Editar", systemImage: "pencil")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(role: .destructive) {
                        confirmarEliminar = true
                    } label: {
                        Label("Eliminar", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        }
        .navigationTitle("Recuerdo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    cambiarFavorito()
                } label: {
                    Image(systemName: recuerdo.favorito ? "heart.fill" : "heart")
                        .foregroundStyle(.pink)
                }
            }
        }
        .onAppear { sensor.iniciar() }
        .onDisappear {
            sensor.detener()
            audio.detenerReproduccion()
        }
        .onReceive(reloj) { _ in
            if efectoActivo { sensor.leer() }
            audio.revisarSiTermino()
        }
        .sheet(isPresented: $mostrarEditar) {
            FormularioRecuerdoView(recuerdo: recuerdo)
        }
        .confirmationDialog("¿Eliminar este recuerdo?", isPresented: $confirmarEliminar, titleVisibility: .visible) {
            Button("Eliminar", role: .destructive) {
                //primero regresamos a la lista y luego se borra
                dismiss()
                recuerdo.eliminar(en: viewContext)
            }
            Button("Cancelar", role: .cancel) { }
        }
    }

    // MARK: - Tarjeta con la foto (acelerómetro + doble tap)

    private var tarjetaFoto: some View {
        //grados que se inclina la tarjeta (máximo 25)
        let girarY = efectoActivo ? max(-25, min(25, sensor.inclinacionX * 30)) : 0
        let girarX = efectoActivo ? max(-25, min(25, sensor.inclinacionY * 30)) : 0

        //El contenedor (Color) es el que decide el tamaño: ancho de la pantalla x 320.
        //La foto va en un overlay para que .scaledToFill() NO pueda hacer la
        //tarjeta más ancha que la pantalla (eso recorría todo a la izquierda).
        return Color.indigo.opacity(0.2)
            .frame(maxWidth: .infinity)
            .frame(height: 320)
            .overlay {
                if let imagen = recuerdo.imagen {
                    Image(uiImage: imagen)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "photo").font(.largeTitle)
                }
            }
            //corazón grande que aparece al dar doble tap
            .overlay {
                Image(systemName: "heart.fill")
                    .font(.system(size: 90))
                    .foregroundStyle(.white)
                    .shadow(radius: 10)
                    .scaleEffect(mostrarCorazon ? 1 : 0.3)
                    .opacity(mostrarCorazon ? 1 : 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.3), radius: 12, x: -girarY / 2, y: 10 + girarX / 2)
        //aquí se usa el sensor: la tarjeta gira según la inclinación del teléfono
        .rotation3DEffect(.degrees(girarY), axis: (x: 0, y: 1, z: 0))
        .rotation3DEffect(.degrees(-girarX), axis: (x: 1, y: 0, z: 0))
        .animation(.easeOut(duration: 0.15), value: girarY)
        .animation(.easeOut(duration: 0.15), value: girarX)
        //gesto DOBLE TAP: marcar como favorito
        .onTapGesture(count: 2) {
            if !recuerdo.favorito { cambiarFavorito() }
            withAnimation(.spring) { mostrarCorazon = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation { mostrarCorazon = false }
            }
        }
    }

    private var informacionSensor: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Mover tarjeta al inclinar", isOn: $efectoActivo)
                .disabled(!sensor.disponible)
            if sensor.disponible {
                Text("Inclinación  X: \(sensor.inclinacionX, specifier: "%.2f")   Y: \(sensor.inclinacionY, specifier: "%.2f")")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            } else {
                Text("El acelerómetro solo funciona en un iPhone físico.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text("Tip: toca dos veces la foto para marcarla como favorita ❤️")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Audio

    @ViewBuilder
    private var seccionAudio: some View {
        if let nombreAudio = recuerdo.audio {
            Button {
                audio.alternarReproduccion(de: nombreAudio)
            } label: {
                Label(audio.reproduciendo ? "Detener audio" : "Reproducir audio del recuerdo",
                      systemImage: audio.reproduciendo ? "stop.circle.fill" : "play.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.indigo.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Mapa (GPS)

    @ViewBuilder
    private var seccionMapa: some View {
        if recuerdo.tieneUbicacion {
            let coordenada = CLLocationCoordinate2D(latitude: recuerdo.latitud, longitude: recuerdo.longitud)
            VStack(alignment: .leading, spacing: 8) {
                Text("¿Dónde fue?").font(.headline)
                Map(
                    position: .constant(.region(MKCoordinateRegion(
                        center: coordenada,
                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                    ))),
                    interactionModes: []
                ) {
                    Marker(recuerdo.titulo ?? "Recuerdo", coordinate: coordenada)
                        .tint(.indigo)
                }
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                Text("Lat: \(recuerdo.latitud, specifier: "%.5f")  Lon: \(recuerdo.longitud, specifier: "%.5f")")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func cambiarFavorito() {
        recuerdo.favorito.toggle()
        try? viewContext.save()
    }
}

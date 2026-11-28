//
//  ListaRecuerdosView.swift
//  MiAnuarioTec
//
//  PANTALLA 1 (principal): línea de tiempo con todos los recuerdos.
//  Gestos:
//   - Tap en un recuerdo -> abre el detalle.
//   - Tap en el corazón -> marca / desmarca como favorito.
//   - Swipe a la izquierda -> eliminar.
//   - Swipe a la derecha -> editar.
//

import SwiftUI
import CoreData

struct ListaRecuerdosView: View {
    @Environment(\.managedObjectContext) private var viewContext

    //lee los recuerdos guardados en Core Data, del más reciente al más antiguo
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(key: "fecha", ascending: false)],
        animation: .default
    ) private var recuerdos: FetchedResults<Recuerdo>

    @State private var soloFavoritos = false
    @State private var mostrarFormulario = false
    @State private var recuerdoAEditar: Recuerdo?
    @State private var recuerdoAEliminar: Recuerdo?
    @State private var confirmarEliminar = false

    private var recuerdosFiltrados: [Recuerdo] {
        if soloFavoritos {
            return recuerdos.filter { $0.favorito }
        }
        return Array(recuerdos)
    }

    var body: some View {
        NavigationStack {
            List {
                if !recuerdosFiltrados.isEmpty {
                    Text("Tip: desliza → para editar o ← para eliminar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                ForEach(recuerdosFiltrados, id: \.objectID) { recuerdo in
                    NavigationLink {
                        DetalleRecuerdoView(recuerdo: recuerdo)
                    } label: {
                        FilaRecuerdo(recuerdo: recuerdo) {
                            cambiarFavorito(recuerdo)
                        }
                    }
                    //swipe hacia la izquierda
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            recuerdoAEliminar = recuerdo
                            confirmarEliminar = true
                        } label: {
                            Label("Eliminar", systemImage: "trash")
                        }
                    }
                    //swipe hacia la derecha
                    .swipeActions(edge: .leading) {
                        Button {
                            recuerdoAEditar = recuerdo
                        } label: {
                            Label("Editar", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                }
            }
            .overlay {
                if recuerdosFiltrados.isEmpty {
                    ContentUnavailableView(
                        soloFavoritos ? "Sin favoritos" : "Tu anuario está vacío",
                        systemImage: soloFavoritos ? "heart.slash" : "book.closed",
                        description: Text(soloFavoritos
                                          ? "Toca el corazón de un recuerdo para marcarlo."
                                          : "Toca + para guardar tu primer recuerdo del Tec.")
                    )
                }
            }
            .navigationTitle("Mi Anuario Tec")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation { soloFavoritos.toggle() }
                    } label: {
                        Image(systemName: soloFavoritos ? "heart.fill" : "heart")
                            .foregroundStyle(.pink)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        mostrarFormulario = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
            //formulario para un recuerdo nuevo
            .sheet(isPresented: $mostrarFormulario) {
                FormularioRecuerdoView(recuerdo: nil)
            }
            //formulario para editar uno que ya existe
            .sheet(item: $recuerdoAEditar) { recuerdo in
                FormularioRecuerdoView(recuerdo: recuerdo)
            }
            .confirmationDialog("¿Eliminar este recuerdo?", isPresented: $confirmarEliminar, titleVisibility: .visible) {
                Button("Eliminar", role: .destructive) {
                    if let recuerdoAEliminar {
                        withAnimation { recuerdoAEliminar.eliminar(en: viewContext) }
                    }
                }
                Button("Cancelar", role: .cancel) { }
            } message: {
                Text("Se borrarán la foto y el audio. Esta acción no se puede deshacer.")
            }
        }
    }

    private func cambiarFavorito(_ recuerdo: Recuerdo) {
        recuerdo.favorito.toggle()
        try? viewContext.save()
    }
}

//diseño de cada renglón de la lista
struct FilaRecuerdo: View {
    @ObservedObject var recuerdo: Recuerdo
    let alTocarCorazon: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let imagen = recuerdo.imagen {
                Image(uiImage: imagen)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 70, height: 70)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.indigo.opacity(0.15))
                    .frame(width: 70, height: 70)
                    .overlay { Image(systemName: "photo").foregroundStyle(.indigo) }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(recuerdo.titulo ?? "Sin título")
                    .font(.headline)
                Label(recuerdo.categoria ?? "Momento",
                      systemImage: Recuerdo.simbolo(de: recuerdo.categoria ?? ""))
                    .font(.caption)
                    .foregroundStyle(.indigo)
                Text(recuerdo.fechaTexto)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if recuerdo.audio != nil {
                    Label("Con audio", systemImage: "waveform")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            //gesto TAP: marcar como favorito sin abrir el detalle
            Button(action: alTocarCorazon) {
                Image(systemName: recuerdo.favorito ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundStyle(.pink)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ListaRecuerdosView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

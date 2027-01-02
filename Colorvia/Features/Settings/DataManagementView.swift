import SwiftUI

struct DataManagementView: View {
  @Environment(AppState.self) private var appState
  @State private var exportDocument = VisitDataDocument()
  @State private var showingExporter = false
  @State private var showingImporter = false
  @State private var resultMessage: String?
  @State private var pendingImportData: Data?
  @State private var orphanedParentCodes: [String] = []
  let onRequestReset: () -> Void

  var body: some View {
    List {
      Section {
        Button {
          do {
            exportDocument = VisitDataDocument(data: try appState.exportedVisitData())
            showingExporter = true
          } catch {
            resultMessage = error.localizedDescription
          }
        } label: {
          Label(L10n.text("settings.export_json"), systemImage: "square.and.arrow.up")
        }

        Button {
          showingImporter = true
        } label: {
          Label(L10n.text("settings.import_json"), systemImage: "square.and.arrow.down")
        }
      } footer: {
        Text(L10n.text("settings.json_footer"))
      }

      Section {
        Button(L10n.text("settings.reset_all"), role: .destructive) {
          onRequestReset()
        }
      } footer: {
        Text(L10n.text("settings.data_management_footer"))
      }
    }
    .scrollContentBackground(.hidden)
    .background(ColorviaTheme.background)
    .navigationTitle(L10n.text("settings.data_management"))
    .navigationBarTitleDisplayMode(.inline)
    .fileExporter(
      isPresented: $showingExporter,
      document: exportDocument,
      contentType: .json,
      defaultFilename: "colorvia-visits"
    ) { result in
      if case .failure(let error) = result {
        resultMessage = error.localizedDescription
      }
    }
    .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
      switch result {
      case .success(let url):
        Task {
          let accessed = url.startAccessingSecurityScopedResource()
          defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
          }
          do {
            let data = try Data(contentsOf: url)
            do {
              try await appState.importVisitData(data)
            } catch VisitDataImportError.unvisitedParentCountries(let codes) {
              pendingImportData = data
              orphanedParentCodes = codes
              return
            }
            resultMessage = L10n.text("settings.import_complete")
          } catch {
            resultMessage = error.localizedDescription
          }
        }
      case .failure(let error):
        resultMessage = error.localizedDescription
      }
    }
    .alert(
      L10n.text("settings.data_management"),
      isPresented: Binding(
        get: { resultMessage != nil },
        set: { if !$0 { resultMessage = nil } }
      )
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(resultMessage ?? "")
    }
    .confirmationDialog(
      L10n.text("settings.import_parent_title"),
      isPresented: Binding(
        get: { pendingImportData != nil },
        set: {
          if !$0 {
            pendingImportData = nil
            orphanedParentCodes = []
          }
        }
      ),
      titleVisibility: .visible
    ) {
      Button(L10n.text("settings.import_repair_parents")) {
        completePendingImport(repairParents: true)
      }
      Button(L10n.text("settings.import_skip_regions")) {
        completePendingImport(repairParents: false)
      }
      Button(L10n.text("common.cancel"), role: .cancel) {}
    } message: {
      Text(orphanedParentCodes.joined(separator: ", "))
    }
  }

  private func completePendingImport(repairParents: Bool) {
    guard let data = pendingImportData else { return }
    pendingImportData = nil
    Task {
      do {
        try await appState.importVisitData(data, repairUnvisitedParents: repairParents)
        resultMessage = L10n.text("settings.import_complete")
      } catch {
        resultMessage = error.localizedDescription
      }
      orphanedParentCodes = []
    }
  }
}

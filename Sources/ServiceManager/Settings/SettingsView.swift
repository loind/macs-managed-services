import SwiftUI
import ServiceManagerCore

struct SettingsView: View {
    @StateObject private var viewModel: SettingsViewModel
    @State private var selectedId: String?
    @State private var showingForm = false
    @State private var isEditing = false

    // Form bindings
    @State private var formName = ""
    @State private var formCommand = ""
    @State private var formWorkingDir = "~/"
    @State private var formAutoStart = false

    private var selectedService: ServiceConfig? {
        viewModel.services.first { $0.id == selectedId }
    }

    init(viewModel: SettingsViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 0) {
            List(viewModel.services, id: \.id, selection: $selectedId) { service in
                HStack {
                    VStack(alignment: .leading) {
                        Text(service.name)
                            .font(.headline)
                        Text(service.command)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if service.autoStart {
                        Image(systemName: "bolt.fill")
                            .foregroundStyle(.yellow)
                    }
                }
                .padding(.vertical, 4)
            }
            .listStyle(.inset)
            .frame(minWidth: 400, minHeight: 200)

            Divider()

            HStack {
                Button("Add") {
                    isEditing = false
                    formName = ""; formCommand = ""; formWorkingDir = "~/"; formAutoStart = false
                    showingForm = true
                }

                Button("Edit") {
                    guard let svc = selectedService else { return }
                    isEditing = true
                    formName = svc.name; formCommand = svc.command
                    formWorkingDir = svc.workingDir; formAutoStart = svc.autoStart
                    showingForm = true
                }
                .disabled(selectedId == nil)

                Button("Delete") {
                    guard let id = selectedId else { return }
                    viewModel.deleteService(id: id)
                    selectedId = nil
                }
                .disabled(selectedId == nil)

                Spacer()

                Button("Reload") {
                    try? viewModel.loadConfig()
                    selectedId = nil
                }
            }
            .padding()
        }
        .sheet(isPresented: $showingForm) { formSheet }
        .onAppear { try? viewModel.loadConfig() }
    }

    private var formSheet: some View {
        VStack {
            Text(isEditing ? "Edit Service" : "Add Service")
                .font(.headline)
                .padding(.top)

            ServiceFormView(
                name: $formName, command: $formCommand,
                workingDir: $formWorkingDir, autoStart: $formAutoStart
            )

            HStack {
                Button("Cancel") { showingForm = false }
                Button(isEditing ? "Update" : "Add") {
                    let config = ServiceConfig(
                        name: formName, command: formCommand,
                        workingDir: formWorkingDir, autoStart: formAutoStart
                    )
                    if isEditing {
                        try? viewModel.updateService(
                            id: selectedId!,
                            name: formName, command: formCommand,
                            workingDir: formWorkingDir, autoStart: formAutoStart
                        )
                    } else {
                        try? viewModel.addService(config)
                    }
                    showingForm = false
                }
                .disabled(formName.isEmpty || formCommand.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.bottom)
        }
        .frame(width: 400)
    }
}

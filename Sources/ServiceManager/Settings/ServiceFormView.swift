import SwiftUI

struct ServiceFormView: View {
    @Binding var name: String
    @Binding var command: String
    @Binding var workingDir: String
    @Binding var autoStart: Bool

    var body: some View {
        Form {
            TextField("Name", text: $name)
            TextField("Command", text: $command)
            TextField("Working directory", text: $workingDir)
            Toggle("Auto-start on launch", isOn: $autoStart)
        }
        .padding()
    }
}

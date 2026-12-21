import AVFoundation
import PhotosUI
import SwiftUI

// Scan any UPI QR code and pay it through an installed UPI app
struct ScannerView: View {
    var onRecord: (UPIPaymentRequest, Transaction.TransactionStatus) async -> Void = { _, _ in }

    @State private var cameraAccess: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var scannedCode: UPIQRCode?
    @State private var errorMessage: String?
    @State private var photoItem: PhotosPickerItem?
    @State private var isCameraActive = true

    private var hasCamera: Bool { AVCaptureDevice.default(for: .video) != nil }

    var body: some View {
        NavigationStack {
            ZStack {
                Color("ThemeBackground").ignoresSafeArea()
                VStack(spacing: CardMetrics.stackSpacing) {
                    scannerArea
                    if let errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                    }
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Choose QR from Photos", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    Spacer(minLength: 0)
                }
                .padding(CardMetrics.screenPadding)
            }
            .navigationTitle("Scan & Pay")
            .mainScreenChrome()
            .task { await requestCameraIfNeeded() }
            .onAppear { isCameraActive = true }
            .onDisappear { isCameraActive = false }
            .onChange(of: photoItem) { _, item in
                Task { await readPhoto(item) }
            }
            .sheet(item: $scannedCode) { code in
                ScanPaySheet(code: code, onRecord: onRecord)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    @ViewBuilder
    private var scannerArea: some View {
        ZStack {
            RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous)
                .fill(Color.black)
            if isCameraLive {
                QRCameraView { handle($0) }
                    .clipShape(RoundedRectangle(cornerRadius: CardMetrics.heroCornerRadius, style: .continuous))
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 4)
                    .frame(width: 220, height: 220)
                    .accessibilityHidden(true)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: hasCamera ? "camera.fill" : "camera.metering.unknown")
                        .font(.largeTitle)
                    Text(cameraMessage)
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                    if cameraAccess == .denied {
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .foregroundStyle(.white)
                .padding()
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel("QR code scanner. Point the camera at a UPI QR code.")
    }

    private var isCameraLive: Bool {
        hasCamera && cameraAccess == .authorized && isCameraActive && scannedCode == nil
    }

    private var cameraMessage: String {
        if !hasCamera { return "No camera on this device. Choose a QR image from Photos instead." }
        switch cameraAccess {
        case .denied, .restricted: return "Camera access is off. Allow it in Settings to scan QR codes."
        default: return "Point the camera at any UPI QR code"
        }
    }

    private func requestCameraIfNeeded() async {
        guard hasCamera, cameraAccess == .notDetermined else { return }
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        cameraAccess = granted ? .authorized : .denied
    }

    private func handle(_ string: String) {
        guard scannedCode == nil else { return }
        if let code = UPIQRCode(string: string) {
            errorMessage = nil
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            scannedCode = code
        } else {
            errorMessage = "That QR code isn't a UPI payment code."
        }
    }

    private func readPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        defer { photoItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let string = QRImageReader.readCode(from: image) else {
            errorMessage = "No QR code found in that image."
            return
        }
        handle(string)
    }
}

extension UPIQRCode: Identifiable {
    var id: String { "\(payeeUPI)|\(amount ?? 0)|\(reference ?? "")" }
}

// Confirm payee and amount, then hand off to a UPI app
private struct ScanPaySheet: View {
    let code: UPIQRCode
    let onRecord: (UPIPaymentRequest, Transaction.TransactionStatus) async -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var amountText: String
    @State private var note: String
    @State private var errorMessage: String?

    @State private var paymentStart: UPIPaymentStart?

    init(code: UPIQRCode, onRecord: @escaping (UPIPaymentRequest, Transaction.TransactionStatus) async -> Void) {
        self.code = code
        self.onRecord = onRecord
        _amountText = State(initialValue: code.amount.map { String(format: "%.2f", $0) } ?? "")
        _note = State(initialValue: code.note ?? "")
    }

    private var amount: Double? {
        Double(amountText).flatMap { $0 > 0 ? $0 : nil }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: CardMetrics.stackSpacing) {
                    VStack(spacing: 8) {
                        IconBadge(systemName: "person.crop.circle.fill", tint: .accentColor, size: 56)
                        Text(code.displayName).font(.title3.weight(.semibold))
                        Text(code.payeeUPI).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .cardStyle()

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Amount").font(.subheadline).foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("₹").font(.title.weight(.semibold))
                            TextField("0", text: $amountText)
                                .keyboardType(.decimalPad)
                                .font(.largeTitle.weight(.bold))
                                .disabled(code.amount != nil)
                                .accessibilityLabel("Amount in rupees")
                        }
                        TextField("Add a note", text: $note)
                            .padding(12)
                            .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .cardStyle()

                    if let errorMessage {
                        Text(errorMessage).font(.footnote).foregroundStyle(.red)
                    }

                    VStack(spacing: 10) {
                        Text("Pay with").font(.subheadline).foregroundStyle(.secondary)
                        UPIAppIconRow { app in Task { await pay(with: app) } }
                            .disabled(amount == nil)
                            .opacity(amount == nil ? 0.4 : 1)
                    }
                }
                .padding(CardMetrics.screenPadding)
            }
            .background(Color("ThemeBackground"))
            .navigationTitle("Pay")
            .navigationBarTitleDisplayMode(.inline)
            .upiPaymentFlow(start: $paymentStart) { request, status in
                await onRecord(request, status)
                dismiss()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func pay(with app: UPIApp) async {
        guard let amount else { return }
        let request = UPIPaymentRequest(
            payeeUPI: code.payeeUPI,
            payeeName: code.displayName,
            amount: amount,
            transactionNote: note.isEmpty ? "SpendWise payment" : note,
            transactionId: code.reference ?? "",   // only merchant QR codes carry a reference
            callbackURL: ""
        )
        // Shop QR codes carry a merchant code and may be deep-linked; personal ones may not
        paymentStart = UPIPaymentStart(request: request, app: app, isMerchant: code.merchantCode != nil)
    }
}

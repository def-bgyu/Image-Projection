import SwiftUI

struct TraceLightRootView: View {
    @StateObject private var camera = CameraManager()

    @State private var referenceImage: UIImage?
    @State private var showPicker = false

    @State private var overlayOpacity = 0.55
    @State private var dragOffset = CGSize.zero
    @State private var lastDragOffset = CGSize.zero

    @State private var pinchScale: CGFloat = 1
    @State private var lastPinchScale: CGFloat = 1

    @State private var rotationRadians: CGFloat = 0
    @State private var lastRotationRadians: CGFloat = 0

    @State private var flipHorizontal = false
    @State private var flipVertical = false

    @State private var showThirdsGrid = false
    @State private var showCrosshair = false

    var body: some View {
        ZStack {
            CameraPreview(session: camera.session)
                .ignoresSafeArea()

            overlayStack

            if let message = camera.setupFailedMessage {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }

            VStack {
                Spacer()
                bottomToolbar
            }
        }
        .background(Color.black)
        .statusBarHidden(true)
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
        .sheet(isPresented: $showPicker) {
            PhotoLibraryPicker(image: $referenceImage, isPresented: $showPicker)
        }
    }

    private var overlayStack: some View {
        ZStack {
            if showThirdsGrid {
                RuleOfThirdsGrid()
                    .allowsHitTesting(false)
            }

            if showCrosshair {
                CrosshairOverlay()
                    .allowsHitTesting(false)
            }

            if let uiImage = referenceImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .opacity(overlayOpacity)
                    .scaleEffect(
                        x: pinchScale * (flipHorizontal ? -1 : 1),
                        y: pinchScale * (flipVertical ? -1 : 1),
                        anchor: .center
                    )
                    .rotationEffect(.radians(Double(rotationRadians)))
                    .offset(x: dragOffset.width, y: dragOffset.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .simultaneousGesture(dragGesture)
                    .simultaneousGesture(magnificationGesture)
                    .simultaneousGesture(rotationGesture)
            }
        }
        .ignoresSafeArea()
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = CGSize(
                    width: lastDragOffset.width + value.translation.width,
                    height: lastDragOffset.height + value.translation.height
                )
            }
            .onEnded { _ in
                lastDragOffset = dragOffset
            }
    }

    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                pinchScale = lastPinchScale * value
            }
            .onEnded { _ in
                lastPinchScale = pinchScale
            }
    }

    private var rotationGesture: some Gesture {
        RotationGesture()
            .onChanged { angle in
                rotationRadians = lastRotationRadians + CGFloat(angle.radians)
            }
            .onEnded { _ in
                lastRotationRadians = rotationRadians
            }
    }

    private var bottomToolbar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Text("Opacity")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 52, alignment: .leading)
                Slider(value: $overlayOpacity, in: 0.05...1)
                    .tint(.white)
            }
            .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ToolbarIconButton(
                        systemImage: "photo.on.rectangle.angled",
                        label: "Image",
                        isOn: false
                    ) {
                        showPicker = true
                    }

                    ToolbarToggleButton(
                        systemImage: "grid",
                        label: "⅓ Grid",
                        isOn: $showThirdsGrid
                    )

                    ToolbarToggleButton(
                        systemImage: "plus.viewfinder",
                        label: "Crosshair",
                        isOn: $showCrosshair
                    )

                    ToolbarIconButton(
                        systemImage: "arrow.left.and.right",
                        label: "Flip H",
                        isOn: flipHorizontal
                    ) {
                        flipHorizontal.toggle()
                    }

                    ToolbarIconButton(
                        systemImage: "arrow.up.and.down",
                        label: "Flip V",
                        isOn: flipVertical
                    ) {
                        flipVertical.toggle()
                    }

                    ToolbarIconButton(
                        systemImage: "arrow.counterclockwise",
                        label: "Reset",
                        isOn: false
                    ) {
                        resetOverlayTransform()
                    }
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .padding(.bottom, 4)
        .background(.ultraThinMaterial)
    }

    private func resetOverlayTransform() {
        dragOffset = .zero
        lastDragOffset = .zero
        pinchScale = 1
        lastPinchScale = 1
        rotationRadians = 0
        lastRotationRadians = 0
        flipHorizontal = false
        flipVertical = false
    }
}

private struct RuleOfThirdsGrid: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { path in
                path.move(to: CGPoint(x: w / 3, y: 0))
                path.addLine(to: CGPoint(x: w / 3, y: h))
                path.move(to: CGPoint(x: 2 * w / 3, y: 0))
                path.addLine(to: CGPoint(x: 2 * w / 3, y: h))
                path.move(to: CGPoint(x: 0, y: h / 3))
                path.addLine(to: CGPoint(x: w, y: h / 3))
                path.move(to: CGPoint(x: 0, y: 2 * h / 3))
                path.addLine(to: CGPoint(x: w, y: 2 * h / 3))
            }
            .stroke(Color.white.opacity(0.45), lineWidth: 1)
        }
    }
}

private struct CrosshairOverlay: View {
    var body: some View {
        GeometryReader { geo in
            let cx = geo.size.width / 2
            let cy = geo.size.height / 2
            let len: CGFloat = min(geo.size.width, geo.size.height) * 0.08
            Path { path in
                path.move(to: CGPoint(x: cx - len, y: cy))
                path.addLine(to: CGPoint(x: cx + len, y: cy))
                path.move(to: CGPoint(x: cx, y: cy - len))
                path.addLine(to: CGPoint(x: cx, y: cy + len))
            }
            .stroke(Color.white.opacity(0.85), lineWidth: 1.5)
        }
    }
}

private struct ToolbarIconButton: View {
    let systemImage: String
    let label: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .medium))
                Text(label)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(minWidth: 56)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .foregroundStyle(isOn ? Color.accentColor : Color.primary)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isOn ? Color.accentColor.opacity(0.15) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct ToolbarToggleButton: View {
    let systemImage: String
    let label: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .medium))
                Text(label)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(minWidth: 56)
            .padding(.vertical, 8)
            .padding(.horizontal, 6)
            .foregroundStyle(isOn ? Color.accentColor : Color.primary)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isOn ? Color.accentColor.opacity(0.15) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TraceLightRootView()
}

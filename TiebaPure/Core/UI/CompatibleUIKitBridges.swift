import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - SwiftUI modifiers introduced after iOS 15

extension View {
    /// `.scrollContentBackground(.hidden)`
    @ViewBuilder
    func compatibleScrollContentBackgroundHidden() -> some View {
        if #available(iOS 16.0, *) {
            scrollContentBackground(.hidden)
        } else {
            self
        }
    }

    /// `.scrollIndicators(.hidden)`
    @ViewBuilder
    func compatibleScrollIndicatorsHidden() -> some View {
        if #available(iOS 16.0, *) {
            scrollIndicators(.hidden)
        } else {
            self
        }
    }

    /// `.scrollDismissesKeyboard(.interactively)`
    @ViewBuilder
    func compatibleScrollDismissesKeyboardInteractively() -> some View {
        if #available(iOS 16.0, *) {
            scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }

    /// `.presentationDetents([.large])` + `.presentationDragIndicator(.hidden)`
    @ViewBuilder
    func compatibleLargeSheetPresentation() -> some View {
        if #available(iOS 16.0, *) {
            presentationDetents([.large])
                .presentationDragIndicator(.hidden)
        } else {
            self
        }
    }

    /// `.toolbar(.visible, for: .tabBar)` / `.toolbar(.hidden, for: .tabBar)`
    @ViewBuilder
    func compatibleTabBarVisibility(_ visible: Bool) -> some View {
        if #available(iOS 16.0, *) {
            toolbar(visible ? .visible : .hidden, for: .tabBar)
        } else {
            self
        }
    }
}

// MARK: - Share sheet

/// `ShareLink` replacement that works on iOS 15.
struct CompatibleShareButton<Label: View>: View {
    let items: [Any]
    private let label: () -> Label

    @State private var isPresenting = false

    init(items: [Any], @ViewBuilder label: @escaping () -> Label) {
        self.items = items
        self.label = label
    }

    var body: some View {
        Button {
            isPresenting = true
        } label: {
            label()
        }
        .sheet(isPresented: $isPresenting) {
            CompatibleActivityView(items: items)
        }
    }
}

private struct CompatibleActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Photo picker

/// `PhotosPicker` replacement built on `PHPickerViewController` (iOS 14+).
struct CompatiblePhotoPickerButton<Label: View>: View {
    let selectionLimit: Int
    let onPick: ([Data]) -> Void
    private let label: () -> Label

    @State private var isPresenting = false

    init(
        selectionLimit: Int,
        onPick: @escaping ([Data]) -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.selectionLimit = selectionLimit
        self.onPick = onPick
        self.label = label
    }

    var body: some View {
        Button {
            isPresenting = true
        } label: {
            label()
        }
        .sheet(isPresented: $isPresenting) {
            CompatiblePHPicker(
                selectionLimit: selectionLimit,
                onPick: { datas in
                    isPresenting = false
                    guard datas.isEmpty == false else { return }
                    onPick(datas)
                },
                onCancel: { isPresenting = false }
            )
        }
    }
}

private struct CompatiblePHPicker: UIViewControllerRepresentable {
    let selectionLimit: Int
    let onPick: ([Data]) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .images
        configuration.selectionLimit = max(selectionLimit, 1)
        configuration.preferredAssetRepresentationMode = .current
        let controller = PHPickerViewController(configuration: configuration)
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let onPick: ([Data]) -> Void
        private let onCancel: () -> Void

        init(onPick: @escaping ([Data]) -> Void, onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.onCancel = onCancel
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard results.isEmpty == false else {
                onCancel()
                return
            }

            var datas: [Data?] = Array(repeating: nil, count: results.count)
            let group = DispatchGroup()

            for (index, result) in results.enumerated() {
                let provider = result.itemProvider
                guard provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) else {
                    continue
                }
                group.enter()
                provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, _ in
                    defer { group.leave() }
                    datas[index] = data
                }
            }

            group.notify(queue: .main) {
                self.onPick(datas.compactMap { $0 })
            }
        }
    }
}

// MARK: - Layout fallbacks

/// `ViewThatFits` (iOS 16) with an iOS 15 fallback to the preferred candidate.
struct CompatibleViewThatFits<Primary: View, Secondary: View>: View {
    let axis: Axis.Set
    private let primary: () -> Primary
    private let secondary: () -> Secondary

    init(
        in axis: Axis.Set = .horizontal,
        @ViewBuilder primary: @escaping () -> Primary,
        @ViewBuilder secondary: @escaping () -> Secondary
    ) {
        self.axis = axis
        self.primary = primary
        self.secondary = secondary
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            ViewThatFits(in: axis) {
                primary()
                secondary()
            }
        } else {
            primary()
        }
    }
}

extension View {
    /// `.scrollBounceBehavior(.always, axes:)` (iOS 16.4)
    @ViewBuilder
    func compatibleScrollBounceAlways(axes: Axis.Set = .vertical) -> some View {
        if #available(iOS 16.4, *) {
            scrollBounceBehavior(.always, axes: axes)
        } else {
            self
        }
    }
}

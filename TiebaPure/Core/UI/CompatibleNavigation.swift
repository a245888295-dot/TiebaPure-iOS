import SwiftUI

// MARK: - iOS 15 navigation backport
//
// The app is written against `NavigationStack` / `NavigationPath` (iOS 16).
// These wrappers keep the call sites unchanged while providing an iOS 15
// implementation built on `NavigationView` plus hidden `NavigationLink`s.

/// Registry that lets descendants publish typed destinations to an ancestor
/// `CompatibleRegisteredPathNavigationStack`, mirroring how
/// `.navigationDestination(for:)` works on iOS 16.
final class LegacyNavigationRegistry: ObservableObject {
    @Published private(set) var version = 0

    private var builders: [ObjectIdentifier: (AnyHashable) -> AnyView] = [:]

    func registerSilently<Route: Hashable>(
        _ type: Route.Type,
        destination: @escaping (Route) -> AnyView
    ) {
        let key = ObjectIdentifier(type)
        // Overwrite on every update so the destination builder keeps the
        // latest view state instead of a copy captured on first appearance.
        builders[key] = { value in
            guard let route = value.base as? Route else { return AnyView(EmptyView()) }
            return destination(route)
        }
    }

    func destination(for value: AnyHashable) -> AnyView? {
        builders[ObjectIdentifier(type(of: value.base))]?(value)
    }

    func invalidate() {
        version &+= 1
    }
}

private struct LegacyNavigationRegistryKey: EnvironmentKey {
    static let defaultValue: LegacyNavigationRegistry? = nil
}

extension EnvironmentValues {
    var legacyNavigationRegistry: LegacyNavigationRegistry? {
        get { self[LegacyNavigationRegistryKey.self] }
        set { self[LegacyNavigationRegistryKey.self] = newValue }
    }
}

// MARK: - Stacks

/// Drop-in replacement for `NavigationStack { ... }` without a path.
struct CompatibleNavigationStack<Content: View>: View {
    private let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack {
                content()
            }
        } else {
            NavigationView {
                content()
            }
            .navigationViewStyle(.stack)
        }
    }
}

/// Drop-in replacement for `NavigationStack(path:)` where the destination is
/// supplied directly by the container.
struct CompatiblePathNavigationStack<Route: Hashable, Root: View, Destination: View>: View {
    @Binding private var path: [Route]
    private let root: () -> Root
    private let destination: (Route) -> Destination

    init(
        path: Binding<[Route]>,
        @ViewBuilder root: @escaping () -> Root,
        @ViewBuilder destination: @escaping (Route) -> Destination
    ) {
        _path = path
        self.root = root
        self.destination = destination
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(path: $path) {
                root()
                    .navigationDestination(for: Route.self) { route in
                        destination(route)
                    }
            }
        } else {
            LegacyClosingPathChain(path: $path, root: root, destination: destination)
        }
    }
}

/// Drop-in replacement for `NavigationStack(path:)` whose destinations are
/// registered by descendants through `.compatibleNavigationDestination(for:)`.
struct CompatibleRegisteredPathNavigationStack<Route: Hashable, Root: View>: View {
    @Binding private var path: [Route]
    private let root: () -> Root
    @StateObject private var registry = LegacyNavigationRegistry()

    init(path: Binding<[Route]>, @ViewBuilder root: @escaping () -> Root) {
        _path = path
        self.root = root
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(path: $path) {
                root()
            }
        } else {
            LegacyRegisteredPathChain(path: $path, registry: registry, root: root)
                .environment(\.legacyNavigationRegistry, registry)
        }
    }
}

// MARK: - Legacy chains

private struct LegacyClosingPathChain<Route: Hashable, Root: View, Destination: View>: View {
    @Binding var path: [Route]
    let root: () -> Root
    let destination: (Route) -> Destination

    var body: some View {
        NavigationView {
            root()
                .background(pushLink(at: 0))
                .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private func pushLink(at index: Int) -> some View {
        NavigationLink(
            destination: level(at: index),
            isActive: isActive(at: index),
            label: { EmptyView() }
        )
        .hidden()
    }

    private func isActive(at index: Int) -> Binding<Bool> {
        Binding(
            get: { path.count > index },
            set: { newValue in
                guard newValue == false, path.count > index else { return }
                path.removeSubrange(index...)
            }
        )
    }

    private func level(at index: Int) -> AnyView {
        guard index < path.count else { return AnyView(EmptyView()) }
        let route = path[index]
        return AnyView(
            destination(route)
                .background(pushLink(at: index + 1))
                .navigationBarTitleDisplayMode(.inline)
        )
    }
}

private struct LegacyRegisteredPathChain<Route: Hashable, Root: View>: View {
    @Binding var path: [Route]
    @ObservedObject var registry: LegacyNavigationRegistry
    let root: () -> Root

    var body: some View {
        NavigationView {
            root()
                .background(pushLink(at: 0))
                .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private func pushLink(at index: Int) -> some View {
        NavigationLink(
            destination: level(at: index),
            isActive: isActive(at: index),
            label: { EmptyView() }
        )
        .hidden()
    }

    private func isActive(at index: Int) -> Binding<Bool> {
        Binding(
            get: { path.count > index },
            set: { newValue in
                guard newValue == false, path.count > index else { return }
                path.removeSubrange(index...)
            }
        )
    }

    private func level(at index: Int) -> AnyView {
        guard index < path.count else { return AnyView(EmptyView()) }
        return AnyView(
            LegacyRegisteredDestination(
                route: AnyHashable(path[index]),
                registry: registry
            )
            .background(pushLink(at: index + 1))
            .navigationBarTitleDisplayMode(.inline)
        )
    }
}

private struct LegacyRegisteredDestination: View {
    let route: AnyHashable
    @ObservedObject var registry: LegacyNavigationRegistry

    var body: some View {
        if let destination = registry.destination(for: route) {
            destination
        } else {
            Color.clear
        }
    }
}

// MARK: - Destinations

private struct LegacyBooleanDestination<Destination: View>: ViewModifier {
    @Binding var isPresented: Bool
    let destination: () -> Destination

    func body(content: Content) -> some View {
        content.background(
            NavigationLink(
                destination: destination(),
                isActive: $isPresented,
                label: { EmptyView() }
            )
            .hidden()
        )
    }
}

private struct LegacyDestinationRegistration<Route: Hashable, Destination: View>: ViewModifier {
    @Environment(\.legacyNavigationRegistry) private var registry
    let type: Route.Type
    let destination: (Route) -> Destination

    func body(content: Content) -> some View {
        registry?.registerSilently(type) { route in
            AnyView(destination(route))
        }
        return content.onAppear {
            registry?.invalidate()
        }
    }
}

extension View {
    /// `.navigationDestination(for:)` with an iOS 15 implementation.
    @ViewBuilder
    func compatibleNavigationDestination<Route: Hashable, Destination: View>(
        for type: Route.Type,
        @ViewBuilder destination: @escaping (Route) -> Destination
    ) -> some View {
        if #available(iOS 16.0, *) {
            navigationDestination(for: type, destination: destination)
        } else {
            modifier(LegacyDestinationRegistration(type: type, destination: destination))
        }
    }

    /// `.navigationDestination(isPresented:)` with an iOS 15 implementation.
    @ViewBuilder
    func compatibleNavigationDestination<Destination: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        if #available(iOS 16.0, *) {
            navigationDestination(isPresented: isPresented, destination: destination)
        } else {
            modifier(LegacyBooleanDestination(isPresented: isPresented, destination: destination))
        }
    }
}

/// `NavigationLink { destination } label: { ... }` (iOS 16) with an iOS 15
/// implementation using the value-based initializer.
struct CompatibleNavigationLink<Destination: View, Label: View>: View {
    private let destination: () -> Destination
    private let label: () -> Label

    init(
        @ViewBuilder destination: @escaping () -> Destination,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.destination = destination
        self.label = label
    }

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationLink {
                destination()
            } label: {
                label()
            }
        } else {
            NavigationLink(destination: destination()) {
                label()
            }
        }
    }
}

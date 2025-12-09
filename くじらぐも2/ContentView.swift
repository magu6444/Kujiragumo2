//
//  ContentView.swift
//  くじらぐも2
//
//  Created by yoshino nakashima on 2025/06/10.
//

// ContentView.swift

import SwiftUI
import PencilKit
import CoreImage
import QuartzCore
import MapKit

// -----------------------------------
// MEMO: このセクションのコードは変更ありません
// -----------------------------------

// 完成した雲のデータを保存するための設計図
struct CloudItem: Identifiable, Equatable {
    let id = UUID()
    let image: UIImage
    var coordinate: CLLocationCoordinate2D?

    // 2つの雲が同じかどうかを判断するための、独自のルール
    static func == (lhs: CloudItem, rhs: CloudItem) -> Bool {
        // IDが同じであれば、同じ雲とみなす
        if lhs.id != rhs.id { return false }
        
        // 座標も比較する（両方ともnilか、両方とも同じ値か）
        if let lhsCoord = lhs.coordinate, let rhsCoord = rhs.coordinate {
            return lhsCoord.latitude == rhsCoord.latitude && lhsCoord.longitude == rhsCoord.longitude
        } else {
            // どちらか一方でもcoordinateがnilなら、nil同士の場合のみtrue
            return lhs.coordinate == nil && rhs.coordinate == nil
        }
    }
}

// 地図上に表示される、カスタムのピン（アノテーション）のビュー
struct CloudAnnotationView: View {
    let cloudImage: UIImage
    var isDragging: Bool = false
    @State private var isAnimating = false
    @State private var rotationAngle: Double = 0
    
    var body: some View {
        // 雲の画像
        Image(uiImage: cloudImage)
            .resizable()
            .scaledToFit()
            .frame(width: 100, height: 100)
            .scaleEffect(isDragging ? 1.1 : (isAnimating ? 1.05 : 1.0)) // スケールアニメーション
            .offset(y: isAnimating ? -8 : 0) // 上下のふわふわ
            .rotationEffect(.degrees(rotationAngle)) // ゆっくりとした回転
            .shadow(color: .black.opacity(0.2), radius: isDragging ? 12 : 6, x: 0, y: isDragging ? 6 : 3)
            .animation(
                Animation.easeInOut(duration: 3.0)
                    .repeatForever(autoreverses: true),
                value: isAnimating
            )
            .animation(.easeInOut(duration: 0.2), value: isDragging)
            .onAppear {
                // アニメーション開始
                isAnimating = true
                
                // ゆっくりとした回転アニメーション
                withAnimation(
                    Animation.linear(duration: 20.0)
                        .repeatForever(autoreverses: false)
                ) {
                    rotationAngle = 360
                }
            }
    }
}

// 雲のプレビュー表示用ビュー
struct CloudPreviewView: View {
    let cloud: CloudItem
    @Binding var isPresented: Bool
    
    var body: some View {
        ZStack {
            // 背景のブラー効果
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        isPresented = false
                    }
                }
            
            // プレビューカード
            VStack(spacing: 20) {
                // ヘッダー
                HStack {
                    Text("くもの プレビュー")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isPresented = false
                        }
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.horizontal)
                
                // 雲の画像
                Image(uiImage: cloud.image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 300, maxHeight: 300)
                    .background(
                        RoundedRectangle(cornerRadius: 15)
                            .fill(Color.white)
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    )
                    .cornerRadius(15)
                    .padding(.horizontal)
                
                // 座標情報
                if let coordinate = cloud.coordinate {
                    VStack(spacing: 8) {
                        Text("いち")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 20) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("緯度")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(String(format: "%.6f", coordinate.latitude))
                                    .font(.system(.body, design: .monospaced))
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("経度")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(String(format: "%.6f", coordinate.longitude))
                                    .font(.system(.body, design: .monospaced))
                            }
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.gray.opacity(0.1))
                    )
                    .padding(.horizontal)
                }
                
                Spacer()
            }
            .padding(.top, 50)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(UIColor.systemBackground))
                    .shadow(color: .black.opacity(0.2), radius: 20, x: 0, y: 10)
            )
            .padding(.horizontal, 20)
            .padding(.top, 100)
            .padding(.bottom, 50)
        }
        .transition(.opacity.combined(with: .scale))
    }
}

// アプリの状態を管理するためのenum
enum WorkspaceMode { case empty, tracing, decorating, map }


// -----------------------------------
// MEMO: ContentViewを修正しました
// -----------------------------------

struct ContentView: View {
    // MARK: - 状態変数
    // @StateObject private var locationManager = LocationManager() // LocationManagerは別途定義されていると仮定
    
    @State private var originalImage: UIImage?
    @State private var clippedCloud: UIImage?
    @State private var tracingDrawing = PKDrawing()
    @State private var decorationDrawing = PKDrawing()
    
    @State private var mode: WorkspaceMode = .map
    @State private var showingImagePicker = false
    
    @State private var mapCameraPosition: MapCameraPosition = .region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 35.681236, longitude: 139.767125),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    ))
    
    @State private var savedClouds: [CloudItem] = []
    
    @State private var draggingCloud: CloudItem?
    @State private var isDragTargeted = false // ドラッグターゲット状態を追加
    
    // プレビュー表示用の状態
    @State private var showingCloudPreview = false
    @State private var selectedCloudForPreview: CloudItem?
    
    // MARK: - メインのUI
    var body: some View {
        NavigationSplitView {
            VStack(spacing: 20) {
                Button(action: {
                    resetToInitialState()
                    showingImagePicker = true
                }) {
                    Label("くもをえらぼう", systemImage: "camera.fill")
                        .font(.title2).padding().background(Color.blue).foregroundColor(.white).cornerRadius(10)
                }
                
                Divider()
                
                Text("くもを ちずに　のせよう").font(.caption).foregroundColor(.gray).padding(.horizontal)
                
                ScrollView {
                    if savedClouds.filter({ $0.coordinate == nil }).isEmpty {
                        Text("くもは ここに ならぶよ").foregroundColor(.gray).padding()
                    } else {
                        VStack(spacing: 15) {
                            ForEach(savedClouds.filter { $0.coordinate == nil }) { cloud in
                                VStack {
                                    Image(uiImage: cloud.image)
                                        .resizable().scaledToFit()
                                        .frame(maxWidth: 200)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(Color.white.opacity(0.8))
                                                .shadow(color: .black.opacity(0.1), radius: 3, x: 0, y: 2)
                                        )
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(
                                                    draggingCloud?.id == cloud.id ? Color.blue : Color.clear,
                                                    lineWidth: 3
                                                )
                                        )
                                        .scaleEffect(draggingCloud?.id == cloud.id ? 0.9 : 1.0)
                                        .opacity(draggingCloud?.id == cloud.id ? 0.7 : 1.0)
                                        .animation(.easeInOut(duration: 0.2), value: draggingCloud?.id == cloud.id)
                                        .onDrag {
                                            self.draggingCloud = cloud
                                            return NSItemProvider(object: cloud.id.uuidString as NSString)
                                        }
                                    
                                    // ドラッグヒント
                                    if draggingCloud?.id == cloud.id {
                                        Text("ちずに ドラッグしてね")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                            .padding(.top, 5)
                                            .transition(.opacity)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                }
            }
            .navigationTitle("くもマップ").padding()
            
        } detail: {
            ZStack {
                Color(UIColor.systemGray6).ignoresSafeArea()
                
                switch mode {
                case .tracing:
                    GeometryReader { geometry in
                        ZStack {
                            if let image = originalImage {
                                let imageRect = calculateImageRect(for: image.size, in: geometry.size)
                                
                                // レイヤー1：写真
                                Image(uiImage: image).resizable().scaledToFit()
                                
                                // レイヤー2：なぞるためのキャンバス
                                DrawingView(drawing: $tracingDrawing, isToolPickerVisible: false)
                                    .frame(width: imageRect.width, height: imageRect.height)

                                // レイヤー3：虹色の線
                                if !tracingDrawing.bounds.isEmpty {
                                    Path(tracingDrawing.cgPath)
                                        .stroke(AngularGradient.rainbow, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                                        .blur(radius: 4)
                                        .offset(x: imageRect.origin.x, y: imageRect.origin.y)
                                }
                            }
                        }
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                        .overlay(workspaceButtons(in: geometry.size))
                    }
                case .decorating:
                    if let image = clippedCloud {
                        GeometryReader { geometry in
                            // 【修正点】ここで計算した描画領域のCGRectを、下のボタンのアクションに渡します
                            let imageRect = calculateImageRect(for: image.size, in: geometry.size)
                            
                            ZStack {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: imageRect.width, height: imageRect.height)
                                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                                
                                DrawingView(drawing: $decorationDrawing, isToolPickerVisible: true)
                                    .frame(width: imageRect.width, height: imageRect.height)
                                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                                
                                VStack {
                                    Spacer()
                                    // 【修正点】保存ボタンのアクションで、上で計算した`imageRect`を渡します
                                    Button(action: { saveCloud(drawnIn: imageRect) }) {
                                        Label("ついかする", systemImage: "checkmark.circle.fill")
                                            .font(.title2).fontWeight(.bold).foregroundColor(.white)
                                            .padding().background(Color.indigo).cornerRadius(30).shadow(radius: 5)
                                    }
                                }.padding(30)
                            }
                        }
                    }

                case .map, .empty:
                    MapReader { proxy in
                        Map(position: $mapCameraPosition) {
                            ForEach(savedClouds) { cloud in
                                if let coordinate = cloud.coordinate {
                                    Annotation("", coordinate: coordinate) {
                                        CloudAnnotationView(cloudImage: cloud.image, isDragging: draggingCloud?.id == cloud.id)
                                            .onTapGesture {
                                                // プレビュー表示
                                                selectedCloudForPreview = cloud
                                                withAnimation(.easeInOut(duration: 0.3)) {
                                                    showingCloudPreview = true
                                                }
                                            }
                                    }
                                }
                            }
                        }
                        .mapStyle(.hybrid)
                        .ignoresSafeArea()
                        .overlay(
                            // ドラッグ中の視覚的フィードバック
                            Group {
                                if isDragTargeted {
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.blue, style: StrokeStyle(lineWidth: 3, dash: [10]))
                                        .background(Color.blue.opacity(0.1))
                                        .cornerRadius(20)
                                        .padding(20)
                                        .animation(.easeInOut(duration: 0.3), value: isDragTargeted)
                                }
                            }
                        )
                        .onDrop(of: [.text], isTargeted: $isDragTargeted) { providers, location in
                            guard let draggingCloud = self.draggingCloud else { return false }
                            if let coordinate = proxy.convert(location, from: .local) {
                                if let index = savedClouds.firstIndex(where: { $0.id == draggingCloud.id }) {
                                    // ドロップ成功時のアニメーション
                                    withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                                        savedClouds[index].coordinate = coordinate
                                    }
                                    self.draggingCloud = nil
                                    return true
                                }
                            }
                            self.draggingCloud = nil
                            return false
                        }
                    }
                }
            }
            .navigationTitle("おえかきスペース").navigationBarTitleDisplayMode(.inline)
        }
        // .onAppear(perform: locationManager.requestLocationPermission) // LocationManagerは別途定義されていると仮定
        
        /// 写真の撮影
        .fullScreenCover(isPresented: $showingImagePicker, onDismiss: {
            if self.originalImage != nil { self.mode = .tracing }
        }) {
            ImagePicker(selectedImage: self.$originalImage)
                .ignoresSafeArea()
        }
        // 雲のプレビュー表示
        .overlay(
            Group {
                if showingCloudPreview, let cloud = selectedCloudForPreview {
                    CloudPreviewView(cloud: cloud, isPresented: $showingCloudPreview)
                        .zIndex(1000)
                }
            }
        )
    }
    
    @ViewBuilder
    private func workspaceButtons(in viewSize: CGSize) -> some View {
        VStack {
            Spacer()
            HStack {
                if !tracingDrawing.bounds.isEmpty {
                    HStack(spacing: 16) {
                        Button(action: { NotificationCenter.default.post(name: .undoNotification, object: nil) }) { Image(systemName: "arrow.uturn.backward.circle.fill") }
                        Button(action: { NotificationCenter.default.post(name: .redoNotification, object: nil) }) { Image(systemName: "arrow.uturn.forward.circle.fill") }
                    }.font(.largeTitle).foregroundColor(.white).shadow(color: .black.opacity(0.4), radius: 3)
                }
                Spacer()
                if !tracingDrawing.bounds.isEmpty {
                    Button(action: { clipImage(in: viewSize) }) {
                        Text("きりとる").font(.title2).fontWeight(.bold).foregroundColor(.white)
                            .padding(.horizontal, 30).padding(.vertical, 15).background(Color.green).cornerRadius(30).shadow(color: .black.opacity(0.3), radius: 10, y: 5)
                    }
                }
            }
        }.padding(20)
    }
    
    private func resetToInitialState() {
        originalImage = nil; clippedCloud = nil; tracingDrawing = PKDrawing(); decorationDrawing = PKDrawing(); mode = .map
    }
    
    // 【修正点】背景が透過するように、UIGraphicsImageRendererのフォーマットを指定します
    private func clipImage(in viewSize: CGSize) {
        guard let imageToClip = originalImage else { return }
        let orientedImage = normalizeOrientation(for: imageToClip)
        let drawing = tracingDrawing
        let imageSize = orientedImage.size
        guard !drawing.strokes.isEmpty, drawing.bounds.width > 0, drawing.bounds.height > 0 else { return }
        
        let imageRect = calculateImageRect(for: imageSize, in: viewSize)
        let path = drawing.cgPath
        
        // 変換マトリックスを設定
        var transform = CGAffineTransform.identity
        transform = transform.translatedBy(x: -imageRect.origin.x, y: -imageRect.origin.y)
        transform = transform.scaledBy(x: imageSize.width / imageRect.width, y: imageSize.height / imageRect.height)
        
        guard let transformedPath = path.copy(using: &transform) else { return }
        
        // 【修正点】`opaque`を`false`に設定して透過を許可します
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        
        // 切り抜き処理：元画像をマスクで切り抜く
        let renderer = UIGraphicsImageRenderer(size: imageSize, format: format)
        let clippedImage = renderer.image { context in
            // クリッピングパスを設定
            context.cgContext.addPath(transformedPath)
            context.cgContext.clip()
            
            // 元画像を描画（パスの外側は描画されず、透過が維持される）
            orientedImage.draw(in: CGRect(origin: .zero, size: imageSize))
        }
        
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            self.clippedCloud = clippedImage
            // decorationDrawingをリセットして、新しい落書きができるようにする
            self.decorationDrawing = PKDrawing()
            self.mode = .decorating
        }
    }
    
    // 【修正点】関数全体を、より正確なロジックに書き換えました
    private func saveCloud(drawnIn imageRectOnScreen: CGRect) {
        guard let baseImage = clippedCloud else { return }

        // 【修正点】透過をサポートするフォーマットを作成します
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = baseImage.scale // 元画像のスケールを維持します

        let finalImage = UIGraphicsImageRenderer(size: baseImage.size, format: format).image { context in
            // 1. まず、切り抜いた雲の画像（透過情報を含む）を描画します
            baseImage.draw(in: CGRect(origin: .zero, size: baseImage.size))

            // 2. お絵かきが存在すれば、それを変形して上に重ねます
            if !decorationDrawing.strokes.isEmpty {
                // 描画領域がゼロの場合は処理を中断
                guard imageRectOnScreen.width > 0, imageRectOnScreen.height > 0 else { return }

                // 描画座標を、画面表示サイズから元画像の解像度へと変換するための倍率を計算します
                let scaleX = baseImage.size.width / imageRectOnScreen.width
                let scaleY = baseImage.size.height / imageRectOnScreen.height
                let transform = CGAffineTransform(scaleX: scaleX, y: scaleY)

                // 計算した倍率を使って、お絵かき全体を拡大（または縮小）します
                let transformedDrawing = decorationDrawing.transformed(using: transform)
                
                // 変形後のお絵かきを、最終的な画像サイズでレンダリングします
                let drawingImage = transformedDrawing.image(from: CGRect(origin: .zero, size: baseImage.size), scale: baseImage.scale)

                // レンダリングしたお絵かき画像を、雲の画像の上に重ねて描画します
                drawingImage.draw(in: CGRect(origin: .zero, size: baseImage.size))
            }
        }

        // 完成した画像を新しい雲として保存します
        let newCloud = CloudItem(image: finalImage, coordinate: nil)
        savedClouds.append(newCloud)

        // 次の雲のために状態をリセットします
        decorationDrawing = PKDrawing()
        mode = .map
    }
    
    // -----------------------------------
    // MEMO: このセクションのコードは変更ありません
    // -----------------------------------
    
    private func normalizeOrientation(for image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        defer { UIGraphicsEndImageContext() }
        image.draw(in: CGRect(origin: .zero, size: image.size))
        guard let normalizedImage = UIGraphicsGetImageFromCurrentImageContext() else { return image }
        UIGraphicsEndImageContext()
        return normalizedImage
    }

    private func calculateImageRect(for imageSize: CGSize, in viewSize: CGSize) -> CGRect {
        let imageAspectRatio = imageSize.width / imageSize.height
        let viewAspectRatio = viewSize.width / viewSize.height
        var finalImageRect = CGRect.zero
        if imageAspectRatio > viewAspectRatio {
            finalImageRect.size.width = viewSize.width; finalImageRect.size.height = viewSize.width / imageAspectRatio; finalImageRect.origin.x = 0; finalImageRect.origin.y = (viewSize.height - finalImageRect.size.height) / 2
        } else {
            finalImageRect.size.width = viewSize.height * imageAspectRatio; finalImageRect.size.height = viewSize.height; finalImageRect.origin.x = (viewSize.width - finalImageRect.size.width) / 2; finalImageRect.origin.y = 0
        }
        return finalImageRect
    }
}

// -----------------------------------
// MEMO: このセクションのコードは変更ありません
// -----------------------------------

// DrawingViewやImagePickerなど、ContentView以外で必要なコンポーネント
// これらは元のコードで定義済みと仮定します

//struct DrawingView: UIViewRepresentable {
//    @Binding var drawing: PKDrawing
//    var isToolPickerVisible: Bool
//    
//    func makeUIView(context: Context) -> PKCanvasView {
//        let canvasView = PKCanvasView()
//        canvasView.drawing = drawing
//        canvasView.isOpaque = false
//        canvasView.backgroundColor = .clear
//        canvasView.drawingPolicy = .anyInput
//        
//        let toolPicker = PKToolPicker()
//        toolPicker.addObserver(canvasView)
//        toolPicker.setVisible(isToolPickerVisible, forFirstResponder: canvasView)
//        canvasView.becomeFirstResponder()
//
//        // Undo/Redo通知の受信設定
//        NotificationCenter.default.addObserver(
//            forName: .undoNotification,
//            object: nil,
//            queue: .main) { _ in canvasView.undoManager?.undo() }
//        
//        NotificationCenter.default.addObserver(
//            forName: .redoNotification,
//            object: nil,
//            queue: .main) { _ in canvasView.undoManager?.redo() }
//
//        return canvasView
//    }
//    
//    func updateUIView(_ uiView: PKCanvasView, context: Context) {
//        uiView.drawing = drawing
//    }
//}


extension Notification.Name {
    static let undoNotification = Notification.Name("undoNotification")
    static let redoNotification = Notification.Name("redoNotification")
}

extension PKDrawing {
    var cgPath: CGPath {
        let path = CGMutablePath()
        for stroke in self.strokes {
            let points = stroke.path.map { $0.location }
            if path.isEmpty, let firstPoint = points.first {
                path.move(to: firstPoint)
            }
            path.addLines(between: points)
        }
        path.closeSubpath()
        return path
    }
}

extension AngularGradient {
    static var rainbow: AngularGradient {
        AngularGradient(
            colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red],
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360)
        )
    }
}

// プレビュー
#Preview {
    ContentView()
}

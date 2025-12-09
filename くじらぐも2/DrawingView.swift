//
//  SwiftUIView.swift_DrawingView.swift
//  くじらぐも2
//
//  Created by yoshino nakashima on 2025/06/10.
//

// DrawingView.swift


import SwiftUI
import PencilKit

struct DrawingView: UIViewRepresentable {
    // このViewに渡されるデータ
    @Binding var drawing: PKDrawing
    var isToolPickerVisible: Bool
    var backgroundImage: UIImage? // 背景画像を受け取れるようにする

    // ツールパレット
    private let toolPicker = PKToolPicker()

    // UIKitの部品を作成する場所
    func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        canvasView.drawing = drawing
        canvasView.delegate = context.coordinator
        
        // 【重要】背景を透明にして、下のレイヤーが見えるようにする
        canvasView.isOpaque = false
        canvasView.backgroundColor = .clear
        canvasView.drawingPolicy = .anyInput
        
        // ツールパレットの表示設定
        toolPicker.setVisible(isToolPickerVisible, forFirstResponder: canvasView)
        if isToolPickerVisible {
            toolPicker.addObserver(canvasView)
        }
        canvasView.becomeFirstResponder()
        
        // Undo/Redoのお知らせを聞く設定
        NotificationCenter.default.addObserver(forName: .undoNotification, object: nil, queue: .main) { _ in
            canvasView.undoManager?.undo()
        }
        NotificationCenter.default.addObserver(forName: .redoNotification, object: nil, queue: .main) { _ in
            canvasView.undoManager?.redo()
        }
        
        // 背景画像用のImageViewを作成し、キャンバスの一番下に追加
        if let image = backgroundImage {
            let imageView = UIImageView(image: image)
            imageView.contentMode = .scaleAspectFit
            imageView.frame = canvasView.bounds
            imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            canvasView.insertSubview(imageView, at: 0)
        }
        
        return canvasView
    }

    // SwiftUI側から変更があった場合に呼ばれる場所
    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.drawing = drawing
        toolPicker.setVisible(isToolPickerVisible, forFirstResponder: uiView)
        
        // 背景画像が更新された場合に対応
        if let imageView = uiView.subviews.first(where: { $0 is UIImageView }) as? UIImageView {
            if imageView.image != backgroundImage {
                imageView.image = backgroundImage
            }
        }
    }
    
    // 連絡係を作成する場所
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // 連絡係のクラス定義
    class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: DrawingView
        
        init(_ parent: DrawingView) {
            self.parent = parent
        }
        
        // 描画が変更されたら、データをSwiftUIに伝える
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            DispatchQueue.main.async {
                self.parent.drawing = canvasView.drawing
            }
        }
    }
}

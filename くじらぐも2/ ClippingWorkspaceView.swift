//
//   ClippingWorkspaceView.swift
//  くじらぐも2
//
//  Created by yoshino nakashima on 2025/06/10.
//

// ClippingWorkspaceView.swift

import SwiftUI
import PencilKit

struct ClippingWorkspaceView: UIViewRepresentable {
    var image: UIImage
    @Binding var drawing: PKDrawing

    func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        
        // 写真を表示するためのImageViewを、キャンバスの背景として設定
        let imageView = UIImageView(image: image)
        imageView.contentMode = .scaleAspectFit
        imageView.frame = canvasView.bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        canvasView.insertSubview(imageView, at: 0)

        canvasView.delegate = context.coordinator
        canvasView.isOpaque = false
        canvasView.backgroundColor = .clear
        canvasView.drawingPolicy = .anyInput
        
        // Undo/Redoの通知を受け取る
        NotificationCenter.default.addObserver(forName: .undoNotification, object: nil, queue: .main) { _ in
            canvasView.undoManager?.undo()
        }
        NotificationCenter.default.addObserver(forName: .redoNotification, object: nil, queue: .main) { _ in
            canvasView.undoManager?.redo()
        }
        
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        // drawingが外部から変更された場合（Undo/Redoなど）に、キャンバスに反映
        if uiView.drawing != drawing {
            uiView.drawing = drawing
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: ClippingWorkspaceView

        init(_ parent: ClippingWorkspaceView) {
            self.parent = parent
        }
        
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            DispatchQueue.main.async {
                self.parent.drawing = canvasView.drawing
            }
        }
    }
}

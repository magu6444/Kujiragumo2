//
//  LocationManager.swift
//  くじらぐも2
//
//  Created by yoshino nakashima on 2025/06/16.
//

import Foundation
import CoreLocation

// 位置情報の取得と許可を管理する専門のクラス
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    
    private let locationManager = CLLocationManager()
    
    // アプリ内で共有する、ユーザーの最後の位置情報
    @Published var lastKnownLocation: CLLocation?

    override init() {
        super.init()
        self.locationManager.delegate = self
        self.locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }

    // 位置情報利用の許可をユーザーに求める関数
    func requestLocationPermission() {
        self.locationManager.requestWhenInUseAuthorization()
    }

    // 位置情報の許可状態が変わった時に呼ばれる関数
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // 許可されていれば、現在地の更新を開始
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }
    
    // 位置情報が更新されるたびに呼ばれる関数
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // 最新の位置情報を変数に保存
        lastKnownLocation = locations.last
        // バッテリー節約のため、一度取得したら更新を停止
        manager.stopUpdatingLocation()
    }
    
    // 位置情報の取得に失敗した時に呼ばれる関数
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("位置情報の取得に失敗しました: \(error.localizedDescription)")
    }
}

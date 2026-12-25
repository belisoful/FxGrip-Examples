//
//  FxBrightnessPlugIn.swift
//  PlugIn
//
//  Created by Apple on 8/28/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

import Foundation

@objc(FxBrightnessPlugIn) class FxBrightnessPlugIn : FxGripShaderEffect {
    
    required init?(apiManager: PROAPIAccessing?) {
        super.init(apiManager: apiManager)
        mayRemapTime = false
        changesOutputSize = false
        pixelTransformSupport = FxPixelTransformSupport(kFxPixelTransform_Full)
    }
    
    // PAETileableRemoteBrightness.metal declares the Brightness parameter and draws the frame
    override func shaderSource() -> String? {
        guard let url = Bundle(for: FxBrightnessPlugIn.self).url(forResource: "PAETileableRemoteBrightness", withExtension: "metal") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}

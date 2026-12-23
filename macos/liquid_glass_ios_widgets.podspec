Pod::Spec.new do |s|
  s.name             = 'liquid_glass_ios_widgets'
  s.version          = '0.7.0'
  s.summary          = 'Native macOS 26 Liquid Glass components as Flutter widgets.'
  s.description      = <<-DESC
Wraps native macOS Liquid Glass (AppKit) components as Flutter widgets
via platform views.
                       DESC
  s.homepage         = 'https://github.com/BryceLabs/liquid_glass_ios_widgets'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Husan' => 'startolibov@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'liquid_glass_ios_widgets/Sources/liquid_glass_ios_widgets/**/*.swift'
  s.resource_bundles = { 'liquid_glass_ios_widgets_privacy' => ['liquid_glass_ios_widgets/Sources/liquid_glass_ios_widgets/PrivacyInfo.xcprivacy'] }
  s.dependency 'FlutterMacOS'
  s.platform = :osx, '12.0'
  s.frameworks = 'AppKit'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.9'
end

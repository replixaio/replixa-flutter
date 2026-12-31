Pod::Spec.new do |s|
  s.name             = 'replixa_flutter'
  s.version          = '1.0.0'
  s.summary          = 'Replixa in-app customer chat for Flutter.'
  s.homepage         = 'https://replixa.io'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'Replixa FZE' => 'support@replixa.io' }
  s.source           = { :path => '.' }
  s.source_files     = 'replixa_flutter/Sources/replixa_flutter/**/*.swift'
  s.dependency 'Flutter'
  # Only for apps that turned Swift Package Manager off. See the README.
  s.dependency 'Replixa', '~> 1.0'
  s.platform         = :ios, '16.0'
  s.swift_version    = '5.9'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end

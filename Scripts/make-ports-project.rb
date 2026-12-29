#!/usr/bin/env ruby
# Writes Ports/Ports.xcodeproj. Each plug-in target compiles every file of its folder, so a new port
# needs no change here. Needs the `xcodeproj` gem.
require "xcodeproj"

root = File.expand_path("../Ports", __dir__)
project = Xcodeproj::Project.new(File.join(root, "Ports.xcodeproj"), false, 77)
objects = Xcodeproj::Project::Object

project.build_configurations.each do |config|
  config.build_settings.update(
    "MACOSX_DEPLOYMENT_TARGET" => "14.0",
    "CLANG_ENABLE_OBJC_ARC" => "YES",
    # FxPlug has no module map, and FxGrip's headers include it.
    "CLANG_ALLOW_NON_MODULAR_INCLUDES_IN_FRAMEWORK_MODULES" => "YES",
    "CLANG_CXX_LANGUAGE_STANDARD" => "c++20",
    "GCC_C_LANGUAGE_STANDARD" => "gnu17",
    "CODE_SIGN_STYLE" => "Automatic",
    "CODE_SIGN_IDENTITY" => "-",
    "ENABLE_USER_SCRIPT_SANDBOXING" => "NO",
    # The FxGrip checkout whose adapters the Adapter plug-ins link.
    "FXGRIP_DIR" => "$(SRCROOT)/../../FxGrip",
    "FRAMEWORK_SEARCH_PATHS" => ["$(inherited)", "$(SRCROOT)/../Frameworks", "/Library/Developer/SDKs/FxPlug.sdk/Library/Frameworks", "/Library/Developer/Frameworks"],
    "GCC_TREAT_WARNINGS_AS_ERRORS" => "YES"
  )
end

synced = lambda do |path|
  group = project.new(objects::PBXFileSystemSynchronizedRootGroup)
  group.path = path
  group.source_tree = "<group>"
  project.main_group << group
  group
end

app = project.new_target(:application, "FxGrip Ports", :osx, "14.0", nil, :objc)
app.file_system_synchronized_groups << synced.call("App")
app.build_configurations.each do |config|
  config.build_settings = {
    "PRODUCT_NAME" => "FxGrip Ports", "PRODUCT_BUNDLE_IDENTIFIER" => "com.belisoful.FxGripPorts",
    "GENERATE_INFOPLIST_FILE" => "YES", "CODE_SIGN_ENTITLEMENTS" => "App/App.entitlements",
    "INFOPLIST_KEY_LSApplicationCategoryType" => "public.app-category.video"
  }
end
embed = app.new_copy_files_build_phase("Embed Plug-ins")
embed.symbol_dst_subfolder_spec = :plug_ins

shared = project.main_group.new_group("Shared", "Shared")
main = shared.new_file("main.m")
shared.new_file("PlugIn-Info.plist")
frameworks = project.main_group.new_group("Linked", "../Frameworks")
linked = %w[FxGrip BEFoundation].map { |name| frameworks.new_file("#{name}.framework") }
# The plug-in process starts in FxPlug's code, so each bundle carries the two frameworks.
sdk = %w[FxPlug PluginManager].map { |name| project.main_group.new_file("/Library/Developer/Frameworks/#{name}.framework", :absolute) }

link_adapter = lambda do |settings, adapter|
  paths = %w[bridge/include include external/metal-cpp external/slang-prelude].map { |path| "\"$(FXGRIP_DIR)/#{adapter}/#{path}\"" }
  settings["HEADER_SEARCH_PATHS"] = (settings["HEADER_SEARCH_PATHS"] || ["$(inherited)"]) + paths
  settings["LIBRARY_SEARCH_PATHS"] = ["$(inherited)", "$(SRCROOT)/../Frameworks"]
  settings["OTHER_LDFLAGS"] += ["-ObjC", "-l#{adapter}", "-lc++"]
end

groups = {}
adapters = { "OfxGrip" => "FxGripOfxAdapter", "AEGrip" => "FxGripAEAdapter" }
schemes = {}

[%w[OfxGrip Adapter], %w[OfxGrip Native], %w[AEGrip Adapter], %w[AEGrip Native]].each do |library, form|
  name = "#{library} #{form}"
  target = project.new_target(:bundle, name, :osx, "14.0", nil, :objc)
  group = synced.call("#{library}/#{form}")
  target.file_system_synchronized_groups << group
  # The preset browser looks for the pictures in their folder.
  group.explicit_folders = ["Grade/Presets"] if library == "OfxGrip"
  groups[name] = group
  target.source_build_phase.add_file_reference(main)
  target.frameworks_build_phase.add_file_reference(linked.first)
  copy = target.new_copy_files_build_phase("Embed Frameworks")
  copy.symbol_dst_subfolder_spec = :frameworks
  [linked.first, *sdk].each { |file| copy.add_file_reference(file).settings = { "ATTRIBUTES" => %w[CodeSignOnCopy RemoveHeadersOnCopy] } }
  # FxGrip compiles a kernel's Metal source at run time, so the bundle holds the text and Xcode does not compile it.
  kernels = target.new_shell_script_build_phase("Copy Kernel Sources")
  kernels.always_out_of_date = "1"
  kernels.shell_script = <<~'SH'
    find "$SRCROOT/$PORTS_FOLDER" -name '*.metal' -exec cp {} "$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/" \;
  SH
  adapter = adapters[library]
  target.build_configurations.each do |config|
    config.build_settings = {
      "PRODUCT_NAME" => "FxGripPorts#{library}#{form}", "PRODUCT_BUNDLE_IDENTIFIER" => "com.belisoful.FxGripPorts.#{library}#{form}",
      "INFOPLIST_FILE" => "Shared/PlugIn-Info.plist", "WRAPPER_EXTENSION" => "pluginkit", "MACH_O_TYPE" => "mh_execute",
      "LD_RUNPATH_SEARCH_PATHS" => "@loader_path/../Frameworks", "SKIP_INSTALL" => "YES",
      "PORTS_FOLDER" => "#{library}/#{form}", "EXCLUDED_SOURCE_FILE_NAMES" => "*.metal",
      "OTHER_LDFLAGS" => ["$(inherited)", "-weak_framework", "FxPlug", "-weak_framework", "PluginManager"]
    }
    link_adapter.call(config.build_settings, adapter) if form == "Adapter"
  end
  app.add_dependency(target)
  embed.add_file_reference(target.product_reference).settings = { "ATTRIBUTES" => ["CodeSignOnCopy"] }
end

# The tests compile the ports into the test bundle. Frameworks/Stub holds FxGrip's stand-in for
# FxPlug, whose binary only the host applications carry.
support = synced.call("Tests/Support")
stub = project.main_group.new_group("Stub", "../Frameworks/Stub").new_file("FxPlug.framework")
[%w[OfxGrip Native], %w[AEGrip Native], %w[OfxGrip Adapter]].each do |library, form|
  group = groups["#{library} #{form}"]
  tests = project.new_target(:unit_test_bundle, "#{library} #{form} Tests", :osx, "14.0", nil, :objc)
  [group, synced.call("Tests/#{library}#{form}"), *(support if form == "Native")].each { |folder| tests.file_system_synchronized_groups << folder }
  tests.frameworks_build_phase.add_file_reference(linked.first)
  copy = tests.new_copy_files_build_phase("Embed Frameworks")
  copy.symbol_dst_subfolder_spec = :frameworks
  (linked + [stub]).each { |file| copy.add_file_reference(file).settings = { "ATTRIBUTES" => %w[CodeSignOnCopy] } }
  kernels = tests.new_shell_script_build_phase("Copy Kernel Sources")
  kernels.always_out_of_date = "1"
  kernels.shell_script = <<~'SH'
    find "$SRCROOT/$PORTS_FOLDER" -name '*.metal' -exec cp {} "$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/" \;
  SH
  tests.build_configurations.each do |config|
    config.build_settings = {
      "PRODUCT_NAME" => "#{library}#{form}Tests", "PRODUCT_BUNDLE_IDENTIFIER" => "com.belisoful.FxGripPorts.#{library}#{form}Tests",
      "GENERATE_INFOPLIST_FILE" => "YES", "PORTS_FOLDER" => "#{library}/#{form}", "EXCLUDED_SOURCE_FILE_NAMES" => "*.metal",
      "LD_RUNPATH_SEARCH_PATHS" => "@loader_path/../Frameworks",
      "HEADER_SEARCH_PATHS" => ["$(inherited)", "\"$(FXGRIP_DIR)/FxPlugStub\"", "\"$(SRCROOT)/Tests/Support\""],
      "OTHER_LDFLAGS" => ["$(inherited)", "-weak_framework", "FxPlug", "-framework", "CoreVideo", "-framework", "Metal"]
    }
    link_adapter.call(config.build_settings, adapters[library]) if form == "Adapter"
  end
  scheme = Xcodeproj::XCScheme.new
  scheme.add_test_target(tests)
  schemes[tests.name] = scheme
end
project.save
schemes.each { |name, scheme| scheme.save_as(project.path, name, true) }
